extends RefCounted
## Tier 1 rework groundwork G4: QuotaLedger (units, carry, secure, losses, attainable, the win and the loss) and QuotaObjective (the HUD row,
## the verdicts) and the two looks' tags. No mission uses them yet.


## A director that keeps a ledger, as the Tribute's and the Harvest's will.
class LedgerStub extends MissionDirector:
	var ledger: QuotaLedger

	func quota_ledger() -> QuotaLedger:
		return ledger


static func run(t) -> void:
	_ledger(t)
	_win_and_loss(t)
	_latched(t)
	_objective(t)
	_looks(t)


static func _three(quota := 50) -> QuotaLedger:
	var l := QuotaLedger.new(quota)
	l.add_source("a", 40)
	l.add_source("b", 30)
	l.add_source("c", 30)
	return l


static func _ledger(t) -> void:
	var l := _three()
	t.check(l.left() == 100 and l.attainable() == 100 and l.secured == 0 and l.carried() == 0, "three sources hold 100 units, all attainable")
	t.check(l.carry("a", "x", 15) == 15 and l.units("a") == 25 and l.carried_by("x") == 15 and l.attainable() == 100, "a carrier takes units: attainable is unchanged")
	t.check(l.carry("a", "x", 99) == 25 and l.units("a") == 0 and l.carried_by("x") == 40, "he can take only what is there")
	t.check(l.carry("zz", "x", 5) == 0 and l.carry("b", "y", 0) == 0 and l.carriers() == ["x"], "an unknown source or zero gives nothing")
	t.check(l.secure("x") == 40 and l.secured == 40 and l.carried() == 0 and l.attainable() == 100, "delivery secures the load")
	t.check(l.secure("x") == 0, "a second delivery banks nothing")
	t.check(l.carry("b", "y", 10) == 10 and l.lose_carried("y") == 10 and l.attainable() == 90 and l.carried() == 0, "a dead carrier's load is gone for good")
	t.check(l.lose_source("c") == 30 and l.attainable() == 60 and l.units("c") == 0 and l.cap("c") == 0, "a destroyed source takes its units")
	t.check(l.fill("c", 5) == 0, "a destroyed source takes no more")
	t.check(l.lose_source("nope") == 0 and l.lose_carried("nobody") == 0, "losing nothing costs nothing")
	var g := QuotaLedger.new(10)
	g.add_source("m", 20, 0)
	t.check(g.units("m") == 0 and g.fill("m", 12) == 12 and g.fill("m", 12) == 8 and g.units("m") == 20, "a source fills up to its cap, no further")
	t.check(g.fraction("m") == 1.0 and QuotaLedger.new().fraction("m") == 0.0, "the fraction is 0-1")
	t.check(g.sources() == ["m"] and g.has_source("m") and not g.has_source("q"), "sources are listed in the order added")


static func _win_and_loss(t) -> void:
	var l := _three(60)
	t.check(not l.won() and not l.lost(), "a fresh ledger is neither won nor lost")
	t.check(l.to_cut() == 41, "the god must cut 41 of the 100 to win a 60 quota")
	l.lose_source("c")  # 70 left
	t.check(not l.won() and l.to_cut() == 11, "one source gone is not yet enough")
	l.lose_source("b")  # 40 left
	t.check(l.won() and not l.lost() and l.to_cut() == 0, "attainable below the quota wins")
	var m := _three(60)
	m.carry("a", "x", 40)
	m.carry("b", "x", 20)
	t.check(not m.lost(), "carried is not secured")
	m.secure("x")
	t.check(m.lost() and not m.won(), "secured at the quota loses")
	var z := QuotaLedger.new(0)
	t.check(not z.won() and not z.lost(), "no quota means neither")
	# The exact boundary: attainable == quota is not yet won, secured == quota is lost.
	var e := QuotaLedger.new(50)
	e.add_source("s", 50)
	t.check(not e.won(), "attainable equal to the quota is not a win")
	e.lose_carried("none")
	e.carry("s", "w", 49)
	e.lose_carried("w")
	t.check(e.won() and e.attainable() == 1, "one short is a win")


static func _objective(t) -> void:
	var stub := LedgerStub.new()
	stub.ledger = _three(50)
	var rules := Rules.new()
	rules.director = stub
	var o := QuotaObjective.new("Cut the tribute", "tribute", "Tribute")
	t.check(o.check(rules) == Objective.Status.PENDING and o.hud_text(rules) == "Tribute 0/50 (100 left)", "pending, and the row reads secured/quota and what is left")
	stub.ledger.carry("a", "x", 30)
	stub.ledger.secure("x")
	t.check(o.hud_text(rules) == "Tribute 30/50 (70 left)", "secured 30 of 50, 70 still attainable")
	stub.ledger.lose_source("b")
	stub.ledger.lose_source("c")  # 40 left, secured 30... attainable = 10 + 30 = 40 < 50
	t.check(o.check(rules) == Objective.Status.DONE, "the quota out of reach is done")
	stub.ledger = _three(50)
	stub.ledger.carry("a", "x", 40)
	stub.ledger.carry("b", "x", 10)
	stub.ledger.secure("x")
	t.check(o.check(rules) == Objective.Status.FAILED, "the quota secured is failed")
	t.check(o.reason == "tribute" and o.label == "Cut the tribute", "the label and the reason are free")
	var none := Rules.new()
	t.check(o.check(none) == Objective.Status.PENDING and o.hud_text(none) == "Cut the tribute", "a director with no ledger leaves it pending, labelled")
	rules.director = MissionDirector.new()
	t.check(QuotaObjective.ledger_of(rules.director) == null and o.check(rules) == Objective.Status.PENDING, "a plain director keeps none")
	t.check(QuotaObjective.ledger_of(null) == null, "no director, no ledger")


static func _looks(t) -> void:
	var l := QuotaLedger.new(50)
	l.add_source("h1", 40, -1, Vector2(1, 2))
	l.add_source("h2", 30, -1, Vector2(3, 4))
	l.add_source("h3", 30, -1)  # no point: no tag
	var coin := l.coin_tags(Color.GOLD)
	t.check(coin.size() == 2 and coin[0].label == "40" and coin[0].at == Vector2(1, 2) and coin[0].ring < 0.0, "coin: one gold tag per source with a place, labelled with its coin")
	l.carry("h1", "w", 40)
	t.check(l.coin_tags(Color.GOLD).size() == 1, "a house with no coin left shows none")
	var body := DummyEnemy.new()
	var sat := l.satchel_tags(Color.GOLD, func(who: Variant) -> Variant: return body if who == "w" else null)
	t.check(sat.size() == 1 and sat[0].label == "SATCHEL 40" and sat[0].who == body, "a satchel tag follows its carrier and counts his coin")
	t.check(l.satchel_tags(Color.GOLD, func(_w: Variant) -> Variant: return null).is_empty(), "no body, no tag")
	body.free()
	var ring := l.ring_tags(Color.GOLD)
	t.check(ring.size() == 2 and ring[0].ring == 0.0 and ring[1].ring == 1.0, "ring: a draining fill per source, 1 full, 0 empty")
	l.fill("h1", 10)
	t.check(is_equal_approx(l.ring_tags(Color.GOLD)[0].ring, 0.25), "refilled to a quarter")
	l.lose_source("h2")
	t.check(l.ring_tags(Color.GOLD).size() == 1, "a destroyed granary shows no ring")


## A verdict, once reached, stays: a later fill() cannot undo a win, nor a loss of a carrier a secured loss.
static func _latched(t) -> void:
	var l := QuotaLedger.new(60)
	l.add_source("a", 40)
	l.add_source("b", 30, 0)
	l.add_source("c", 30)
	l.lose_source("c")
	l.lose_source("a")  # 0 + 0 + 0 left: out of reach
	t.check(l.won(), "the quota is out of reach: won")
	l.add_source("d", 100)  # a new source would lift attainable again
	t.check(l.attainable() >= 60 and l.won(), "a new source does not undo the win")
	var r := QuotaLedger.new(60)
	r.add_source("a", 40)
	r.add_source("b", 30)
	r.lose_source("a")
	r.add_source("c", 100)
	t.check(r.won(), "quota 60: a(40), b(30), a lost, c(100) added: won stays")
	var m := QuotaLedger.new(30)
	m.add_source("a", 40, 0)
	m.lose_source("a")
	m.add_source("b", 50)
	t.check(m.won() and m.fill("b", 10) == 0 and m.won(), "won stays won after a fill")
	var k := QuotaLedger.new(20)
	k.add_source("a", 40)
	k.carry("a", "x", 25)
	k.secure("x")
	t.check(k.lost(), "secured at the quota: lost")
	k.lose_carried("x")
	k.lose_source("a")
	t.check(k.lost(), "lost stays lost")
	var g := QuotaLedger.new(20)
	g.add_source("m", 30, 0)  # grain not yet in: 0 attainable, but the verdict is reached only when asked or changed
	g.lose_source("m")
	t.check(g.won() and g.fill("m", 5) == 0 and g.won(), "a destroyed source stays destroyed and the win stays")
