extends RefCounted
## The Trial rules (Tier 2 plan 2): TrialLedger, two categories of two different kinds.


static func run(t) -> void:
	var P := TrialLedger.Cat.PEOPLE
	var PL := TrialLedger.Cat.PLACE
	var C := TrialLedger.Cat.CROWD
	var A := TrialLedger.Cat.ACCUSED

	var l := TrialLedger.new()
	t.check(not l.won() and not l.durable(PL) and l.kinds(PL).is_empty(), "a new ledger: nothing broken, not won")

	# The spec's example: place by SKY twice and crowd by SKY.
	l = TrialLedger.new()
	t.check(l.broke(PL, &"sky", true) == &"durable", "place by sky: durable")
	t.check(l.broke(PL, &"sky", true) == &"already", "place by sky again: already")
	t.check(l.broke(C, &"sky", true) == &"durable" and not l.won(), "place by SKY twice and crowd by SKY: no win")

	# Place by SKY then FIRE, crowd by SKY.
	l = TrialLedger.new()
	l.broke(PL, &"sky", true)
	l.broke(PL, &"fire", true)
	t.check(not l.won(), "place by two kinds alone: not won")
	l.broke(C, &"sky", true)
	t.check(l.won(), "place by SKY then FIRE, crowd by SKY: won")

	# People are one category.
	l = TrialLedger.new()
	t.check(l.broke(P, &"fire", true) == &"durable", "Accuser broken")
	t.check(l.broke(P, &"death", true) == &"already", "Magistrate broken too: the same category")
	t.check(not l.won() and l.kinds(P).size() == 2, "Accuser and Magistrate both broken: one category, not won")

	# Hesta.
	l = TrialLedger.new()
	l.broke(A, &"vanishing", true)
	t.check(not l.won(), "Hesta alone: not won")
	l.broke(PL, &"sky", true)
	t.check(l.won(), "Hesta out of a gate plus place by another kind: won")

	# Skylift on Hesta and on the platform.
	l = TrialLedger.new()
	l.broke(A, &"vanishing", true)
	l.broke(PL, &"vanishing", true)
	t.check(not l.won(), "Skylift on Hesta and on the platform: one kind, no win")

	# Restored.
	l = TrialLedger.new()
	l.broke(PL, &"sky", true)
	l.broke(C, &"fire", true)
	t.check(l.won(), "two kinds, two categories: won")
	l.restored(PL)
	t.check(not l.durable(PL) and l.kinds(PL).is_empty() and not l.won(), "a restored category is no longer durable")
	t.check(l.broke(PL, &"sky", true) == &"durable", "a restored category can break again")

	# Cloak and holds.
	l = TrialLedger.new()
	t.check(l.broke(PL, &"", true) == &"no_kind" and not l.durable(PL), "cloak: no_kind")
	t.check(l.broke(P, &"trance", false) == &"broken" and not l.durable(P) and l.kinds(P).is_empty(), "a hold breaks, not durably")
	l.broke(C, &"fire", true)
	t.check(not l.won(), "a held category never wins")
	t.check(l.broke(P, &"sky", true) == &"durable" and l.won(), "the hold made lasting by another kind: won")
