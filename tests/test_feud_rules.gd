extends RefCounted
## FeudLedger (Tier 2 plan 2): the grudge rules, pure logic.


func _make(n := 3) -> FeudLedger:
	return FeudLedger.new().setup(n)


static func run(t) -> void:
	new()._run(t)


func _run(t) -> void:
	var l := _make()
	t.check(l.offer(0, &"blamed", &"fire", 1) == &"raised" and l.grudge(0) == 50.0, "first act raises 50")
	t.check(l.offer(0, &"attack", &"storm", 2) == &"brawl" and l.grudge(0) == 100.0 and l.brawled(0),
		"two acts of different kinds: 100, brawl")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	t.check(l.offer(0, &"shame", &"fire", 2) == &"same_kind" and l.grudge(0) == 50.0,
		"the same kind twice: same_kind, grudge stays 50")

	l = _make()
	t.check(l.offer(0, &"attack", &"", 1) == &"no_kind" and l.grudge(0) == 0.0, "kind &\"\" (cloak): no_kind")

	l = _make()
	l.offer(0, &"blamed", &"fire", 7)
	t.check(l.offer(0, &"blamed", &"storm", 7) == &"spent" and l.grudge(0) == 50.0,
		"one event offered twice to a district: spent (Review Focus 1)")

	l = _make()
	t.check(l.offer(0, &"blamed", &"fire", 5) == &"raised" and l.offer(1, &"blamed", &"fire", 5) == &"raised"
		and l.grudge(0) == 50.0 and l.grudge(1) == 50.0 and l.grudge(2) == 0.0, "one event, two districts: each raised once")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	l.calm(0, 50.0)
	t.check(l.grudge(0) == 0.0 and l.kinds(0).is_empty(), "calm to 0 forgets the kinds")
	t.check(l.offer(0, &"blamed", &"fire", 2) == &"raised", "the same kind then raises")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	l.halve_all()
	t.check(l.grudge(0) == 25.0 and l.kinds(0) == [&"fire"], "halve_all keeps kinds")
	t.check(l.offer(0, &"attack", &"fire", 2) == &"same_kind", "a halved district still refuses its kind")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	l.offer(0, &"blamed", &"storm", 2)
	l.calm(0, 100.0)
	t.check(l.brawled(0) and l.offer(0, &"blamed", &"plague", 3) == &"brawled" and l.brawls() == 1,
		"a brawled district stays brawled; offers say brawled")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	l.seal()
	t.check(l.offer(0, &"blamed", &"storm", 2) == &"sealed" and l.offer(1, &"blamed", &"fire", 3) == &"sealed"
		and l.grudge(0) == 50.0 and l.grudge(1) == 0.0, "after seal(): sealed, nothing rises")

	l = _make()
	l.offer(0, &"blamed", &"fire", 1)
	l.offer(0, &"blamed", &"storm", 2)
	t.check(not l.won(), "one brawl does not win")
	l.offer(1, &"blamed", &"fire", 3)
	l.offer(1, &"blamed", &"storm", 4)
	t.check(l.won() and l.brawls() == 2, "won() at two brawls")
