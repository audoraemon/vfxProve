extends RefCounted
## UsurperLedger (Tier 2 plan 2, task 4A): command and accusation, pure logic.


static func run(t) -> void:
	var l := UsurperLedger.new()
	t.check(l.fall(&"vey", &"death", &"sky", true) == &"excused" and l.out(&"vey") and l.first_out() == &"vey", "Smite Vey: excused")
	t.check(l.fall(&"brask", &"disgrace", &"earth", false) == &"out" and not l.accused() and l.ready(true), "Scatter disgraces Brask (earth): ready for the council")
	t.check(not l.ready(false), "Oren dead: not ready")
	t.check(not l.won(true, false) and l.won(true, true) and not l.won(false, true), "won = ready and seated by the vote (Tier 2 review)")

	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"sky", true)
	t.check(l.fall(&"brask", &"death", &"fire", true) == &"accused" and l.accused_why() == &"no_accident", "two natural deaths: the second accuses (no_accident)")
	t.check(not l.ready(true) and not l.won(true, true), "an accused Oren is not ready, and the vote cannot seat him")

	l = UsurperLedger.new()
	t.check(l.fall(&"vey", &"death", &"death", true) == &"out" and not l.accused(), "a DEATH kill with an alibi: out")
	l = UsurperLedger.new()
	t.check(l.fall(&"vey", &"death", &"death", false) == &"accused" and l.accused_why() == &"no_alibi", "a DEATH kill without an alibi: accused (no_alibi)")
	l = UsurperLedger.new()
	t.check(l.fall(&"brask", &"vanish", &"vanishing", false) == &"accused", "a vanishing without an alibi is accused too")

	l = UsurperLedger.new()
	var a := l.fall(&"vey", &"disgrace", &"madness", false)
	var b := l.fall(&"brask", &"unfit", &"plague", false)
	t.check(a == &"out" and b == &"out" and not l.accused() and l.ready(true), "disgrace and sickness of two kinds: ready, never accused")

	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"trance", true)
	t.check(l.fall(&"brask", &"death", &"trance", true) == &"accused" and l.accused_why() == &"same_hand", "both out by trance (sleep, sleep): accused same_hand despite alibis")
	l = UsurperLedger.new()
	l.fall(&"vey", &"disgrace", &"trance", false)
	l.fall(&"brask", &"unfit", &"trance", false)
	t.check(l.accused_why() == &"same_hand", "same kind by any means (disgrace, unfit) is same_hand")
	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"sky", true)
	l.fall(&"brask", &"death", &"sky", true)
	t.check(l.accused_why() == &"same_hand", "same_hand wins over no_accident when both apply")

	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"death", true)
	t.check(l.fall(&"vey", &"death", &"fire", false) == &"already_out" and not l.out(&"brask") and not l.accused(), "one fall reported twice: already_out")

	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"death", false)
	t.check(l.accused() and l.freed() and not l.accused() and l.accused_why() == &"", "freed() clears the accusation")
	l.fall(&"brask", &"disgrace", &"madness", false)
	t.check(l.ready(true), "freed, then both out: ready")

	l = UsurperLedger.new()
	t.check(l.fall(&"vey", &"death", &"", false) == &"none" and not l.out(&"vey") and l.first_out() == &"", "cloak's kind &\"\" never counts as a fall")

	# Ruling R3: a same_hand accusation needs a third kind.
	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"trance", true)
	l.fall(&"brask", &"death", &"trance", true)
	t.check(not l.freed() and l.accused(), "R3: freed with no kind does not clear same_hand")
	t.check(not l.freed(&"trance") and l.accused(), "R3: a kind that took both rivals does not free Oren")
	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"death", true)
	l.fall(&"brask", &"disgrace", &"death", false)
	t.check(not l.freed(&"death") and l.accused_why() == &"same_hand", "R3: the kind that took either rival does not free Oren")
	t.check(l.freed(&"wall") and not l.accused() and l.ready(true), "R3: a third kind frees Oren")
	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"sky", true)
	l.fall(&"brask", &"unfit", &"sky", false)
	t.check(not l.freed(&"sky") and l.freed(&"one_fate"), "R3: the same-hand kind fails, a third kind frees")
	l = UsurperLedger.new()
	l.fall(&"vey", &"death", &"death", true)
	l.fall(&"brask", &"death", &"plague", false)
	t.check(l.accused_why() == &"no_alibi" and l.freed(&"death") and not l.accused(), "R3 binds only same_hand: no_alibi clears on any kind")

	# peek(): what a fall would bring, recording nothing (the director's why-not banners).
	l = UsurperLedger.new()
	t.check(l.peek(&"vey", &"death", &"death", false) == &"no_alibi" and l.peek(&"vey", &"death", &"death", true) == &"", "peek: a death without an alibi would be no_alibi")
	t.check(l.peek(&"vey", &"disgrace", &"trance", false) == &"" and not l.out(&"vey") and l.first_out() == &"", "peek: a disgrace brings none, and nothing was recorded")
	l.fall(&"vey", &"death", &"sky", true)
	t.check(l.peek(&"brask", &"disgrace", &"sky", true) == &"same_hand" and l.peek(&"brask", &"death", &"earth", true) == &"no_accident",
		"peek: the same kind is same_hand, a second natural death no_accident")
	t.check(l.peek(&"brask", &"disgrace", &"trance", true) == &"" and l.peek(&"vey", &"death", &"earth", false) == &"" and l.peek(&"brask", &"death", &"", false) == &"",
		"peek: another kind none; an out rival or no kind none")
