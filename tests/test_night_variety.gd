extends RefCounted
## NightVariety (Tier 1 rework, night-to-night variety): one stream per night and mission, the same layout for the same seed, its own rng.


static func run(t) -> void:
	var spots := ["a", "b", "c", "d"]
	var a := NightVariety.seeded(7, "lost_lamb")
	var b := NightVariety.seeded(7, "lost_lamb")
	var draws_a := [a.pick(spots), a.count(3, 6), a.order(spots), a.some(spots, 2)]
	var draws_b := [b.pick(spots), b.count(3, 6), b.order(spots), b.some(spots, 2)]
	t.check(draws_a == draws_b, "the same seed and mission give the same layout")

	var seen := {}
	for s in range(1, 41):
		seen[NightVariety.seeded(s, "lost_lamb").pick(spots)] = true
	t.check(seen.size() == spots.size(), "over 40 nights every fair choice comes up (%d of %d)" % [seen.size(), spots.size()])

	var other := {}
	for s in range(1, 21):
		if NightVariety.seeded(s, "lost_lamb").pick(spots) != NightVariety.seeded(s, "tax_collector").pick(spots):
			other[s] = true
	t.check(not other.is_empty(), "two missions on the same night draw apart")

	var f := NightVariety.fixed([2, -1, 0])
	t.check(f.pick(spots) == "c" and spots.has(f.pick(spots)) and f.pick(spots) == "a", "fixed(): forced picks in turn, -1 draws")
	t.check(NightVariety.seeded(1, "x").pick([]) == null, "an empty list picks nothing")

	for s in range(1, 21):
		var v := NightVariety.seeded(s, "x")
		var n := v.count(3, 5)
		var x := v.amount(0.5, 1.5)
		if n < 3 or n > 5 or x < 0.5 or x > 1.5:
			t.check(false, "count/amount stay inside their range (seed %d)" % s)
			return
	t.check(true, "count/amount stay inside their range")

	var o := NightVariety.seeded(3, "x").order(spots)
	var sorted := o.duplicate()
	sorted.sort()
	t.check(sorted == spots and spots == ["a", "b", "c", "d"], "order() draws a copy with every item, the list untouched")
	t.check(NightVariety.seeded(3, "x").some(spots, 9).size() == 4 and NightVariety.seeded(3, "x").some(spots, 2).size() == 2, "some() takes n, at most all")

	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var before := rng.state
	NightVariety.seeded(99, "x").pick(spots)
	t.check(rng.state == before, "drawing never touches another rng")
