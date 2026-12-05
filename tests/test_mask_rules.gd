extends RefCounted
## The Mask's ledger (Tier 2 plan 2, Task 3A): pure logic over hand-built groups of Person.

var _groups: Array = []
var _roles: Dictionary = {}
var _all: Array[Person] = []


## 4 groups of 3: [timid, aloof, X] where X is the Eye in groups 0 and 1, plain in 2 and 3.
func _make() -> MaskLedger:
	_free_all()
	for g in 4:
		var m: Array[Person] = []
		var rs := [MaskLedger.Role.TIMID, MaskLedger.Role.ALOOF, MaskLedger.Role.EYE if g < 2 else MaskLedger.Role.PLAIN]
		for r in rs:
			var p := Person.new()
			_all.append(p)
			m.append(p)
			_roles[p.get_instance_id()] = r
		_groups.append(m)
	return MaskLedger.new().setup(_groups, _roles)


func _free_all() -> void:
	for p in _all:
		p.free()
	_all.clear()
	_groups = []
	_roles = {}


func _seen(group: int, n: int = 3) -> Array[Person]:
	var out: Array[Person] = []
	for i in n:
		out.append(_groups[group][i])
	return out


func _cands(l: MaskLedger, g: int) -> Array[Person]:
	return l.candidates(g)


static func run(t) -> void:
	var s := new()
	var l := s._make()
	var r := l.test(0, &"fear", &"sky", s._seen(0))
	var c := l.candidates(0)
	t.check(r.result == &"tested" and c.size() == 2 and c.has(s._groups[0][0]) and c.has(s._groups[0][2]),
		"fear alone leaves the Eye and the timid one")
	t.check(r.reactions[s._groups[0][0].get_instance_id()] == &"temple" and r.reactions[s._groups[0][1].get_instance_id()] == &"home",
		"fear reactions follow REACT")
	t.check(not l.unmasked(s._groups[0][2]), "one test alone unmasks nobody")

	l = s._make()
	r = l.test(0, &"wonder", &"death", s._seen(0))
	c = l.candidates(0)
	t.check(c.size() == 2 and c.has(s._groups[0][1]) and c.has(s._groups[0][2]), "wonder alone leaves the Eye and the aloof one")

	l = s._make()
	l.test(0, &"fear", &"sky", s._seen(0))
	r = l.test(0, &"wonder", &"death", s._seen(0))
	c = l.candidates(0)
	t.check(r.result == &"tested" and c.size() == 1 and c[0] == s._groups[0][2] and l.unmasked(s._groups[0][2]),
		"fear then wonder, two kinds: only the Eye, unmasked")
	t.check(not l.unmasked(s._groups[0][0]) and not l.unmasked(s._groups[1][2]) and l.cleared(s._groups[0][0]) and not l.cleared(s._groups[0][2]),
		"only that one is unmasked; the timid one is cleared; other groups untouched")
	l.test(0, &"fear", &"fire", s._seen(0))
	t.check(l.unmasked(s._groups[0][2]) and l.cleared(s._groups[0][1]), "a cleared suspect stays cleared for good")

	l = s._make()
	l.test(0, &"fear", &"death", s._seen(0))
	r = l.test(0, &"wonder", &"death", s._seen(0))
	t.check(r.result == &"same_kind" and r.reactions.is_empty() and l.candidates(0).size() == 2 and not l.unmasked(s._groups[0][2]),
		"fear and wonder of one kind: the second is same_kind, nobody unmasked")
	r = l.test(0, &"fear", &"death", s._seen(0))
	t.check(r.result == &"same_kind", "a repeat of the same test and kind is same_kind too")

	l = s._make()
	l.test(2, &"fear", &"sky", s._seen(2))
	l.test(2, &"wonder", &"death", s._seen(2))
	t.check(l.candidates(2).is_empty() and not l.unmasked(s._groups[2][0]) and not l.unmasked(s._groups[2][2]),
		"a group with no Eye: after both tests, nobody left")

	l = s._make()
	r = l.test(0, &"fear", &"sky", s._seen(0, 1))
	t.check(r.result == &"too_few" and r.reactions.is_empty() and l.candidates(0).size() == 3, "fewer than all of a group saw it: too_few")
	r = l.test(0, &"fear", &"sky", s._seen(0, 2))
	t.check(r.result == &"too_few" and not l.has_seen(0, &"sky") and not l.tested(0, &"fear"), "R27: 2 of 3 is too_few too, and uses nothing up")
	r = l.test(0, &"fear", &"sky", s._seen(0))
	t.check(r.result == &"tested" and l.has_seen(0, &"sky"), "all three: tested, the kind used")

	# R27: a test one member missed does not count; the same kind later, seen by all, still does, and the Eye is unmasked
	l = s._make()
	l.test(0, &"fear", &"plague", [s._groups[0][0], s._groups[0][1]] as Array[Person])  # the Eye (slot 2) was a step away
	l.test(0, &"wonder", &"death", s._seen(0))
	t.check(not l.unmasked(s._groups[0][2]), "R27: after one missed fear test and a wonder test, no proof yet")
	l.test(0, &"fear", &"plague", s._seen(0))
	t.check(l.unmasked(s._groups[0][2]), "R27: the same fear kind again, seen by all, counts and unmasks the Eye")

	# R30: a member inside (an innocent who walked into the Temple) is left out like a dead one
	l = s._make()
	(s._groups[0][0] as Person).inside = true
	t.check(l.test(0, &"fear", &"sky", [s._groups[0][1], s._groups[0][2]] as Array[Person]).result == &"tested",
		"R30: the two outside members seeing it counts while the third is inside")
	l = s._make()
	for p: Person in s._groups[0]:
		p.inside = true
	t.check(l.test(0, &"fear", &"sky", s._seen(0)).result == &"too_few", "R30: nobody outside: too_few")

	# a member who died is nobody: the living two seeing it is all of them
	l = s._make()
	var dead: Person = s._groups[1][1]
	dead.state = DummyEnemy.State.DEAD
	t.check(l.test(1, &"fear", &"sky", [s._groups[1][0], s._groups[1][2]] as Array[Person]).result == &"tested", "R27: the living members seeing it is enough")

	l = s._make()
	t.check(l.test(0, &"fear", &"", s._seen(0)).result == &"no_kind" and l.candidates(0).size() == 3, "cloak: no_kind")
	t.check(l.test(0, &"fear", SignKinds.of("cloak"), s._seen(0)).result == &"no_kind", "the cloak key has no kind")

	l = s._make()
	var both: Array[Person] = s._seen(0)
	both.append_array(s._seen(1))
	var a := l.test(0, &"fear", &"sky", both)
	var b := l.test(1, &"fear", &"sky", both)
	t.check(a.result == &"tested" and b.result == &"tested" and l.candidates(0).size() == 2 and l.candidates(1).size() == 2
		and l.candidates(2).size() == 3, "one event seen by two groups tests each once, and no one else")
	t.check(l.test(0, &"wonder", &"sky", both).result == &"same_kind" and l.test(1, &"wonder", &"death", both).result == &"tested",
		"each group keeps its own kinds")

	# an innocent who saw neither test is never flagged by elimination
	l = s._make()
	var two: Array[Person] = [s._groups[2][0], s._groups[2][1]]
	t.check(l.test(2, &"fear", &"sky", two).result == &"too_few" and l.candidates(2).size() == 3 and not l.unmasked(s._groups[2][2]),
		"R27: an unseen suspect leaves the test uncounted, so nobody is left by elimination")

	# a member freed since the last test (a killed suspect's body) is nobody: reads of the group do not touch him
	l = s._make()
	var gone: Person = s._groups[0][1]
	s._all.erase(gone)
	gone.free()
	t.check(l.candidates(0).size() == 2 and not l.unmasked(s._groups[0][0]) and l.candidates(1).size() == 3,
		"a freed member is left out of candidates and unmasked reads without an error")

	# R20, R21: a wall (WALL) is a fear of its own kind and a lift (VANISHING) a wonder of its own: Decree's and Passage's tests unmask
	l = s._make()
	l.test(0, &"fear", &"wall", s._seen(0))
	r = l.test(0, &"wonder", &"vanishing", s._seen(0))
	t.check(r.result == &"tested" and l.unmasked(s._groups[0][2]) and l.masked(s._groups[0][0]) and not l.masked(s._groups[0][2]),
		"walled in (WALL) and shown a lift (VANISHING): the Eye is unmasked; the cleared stay masked (R19 reads masked())")
	t.check(l.tested(0, &"fear") and l.tested(0, &"wonder") and not l.tested(1, &"fear"), "tested() reads which tests a group has had")

	s._free_all()
