extends RefCounted
## WarMorale (Crusade War spec 6.2, CW12, CW28): the arithmetic of both bars, row by row.


static func run(t) -> void:
	_defection_and_floor(t)
	_great_host_shares(t)
	_cast_caps(t)
	_the_lock(t)
	var m := WarMorale.new().setup(50, 150)
	t.check(m.ours == 100.0 and m.theirs == 100.0 and not m.routed_ours() and not m.routed_theirs() and m.warning() == "",
		"both bars start at 100, nothing routed, no warning")
	t.near(m.per_crusader, 100.0 / (WarMorale.THEIRS_BREAK * 150.0), 0.0001, "a crusader's death is an even share of the share that breaks the host")
	t.near(m.per_militia, 100.0 / (WarMorale.OURS_BREAK * 50.0), 0.0001, "a militia death is an even share of the share that breaks ours")
	m.crusader_died()
	m.militia_died()
	t.near(m.theirs, 100.0 - m.per_crusader, 0.0001, "a crusader's death takes its share")
	t.near(m.ours, 100.0 - m.per_militia, 0.0001, "a militia death takes its share")
	m.setup(50, 150)
	m.bearer_fell()
	t.near(m.theirs, 100.0 - WarMorale.BEARER, 0.0001, "a Standard Bearer's fall costs WarMorale.BEARER")
	m.priest_fell()
	t.near(m.theirs, 100.0 - WarMorale.BEARER - WarMorale.PRIEST, 0.0001, "a War Priest's costs WarMorale.PRIEST")
	m.ram_wrecked()
	t.near(m.theirs, 100.0 - WarMorale.BEARER - WarMorale.PRIEST - WarMorale.RAM_WRECKED, 0.0001, "the ram wrecked costs WarMorale.RAM_WRECKED")
	m.prophet_fell()
	t.near(m.ours, 75.0, 0.0001, "the Prophet's fall: -25 on ours")
	m.gate_struck()
	t.near(m.ours, 72.0, 0.0001, "each ram blow on the gate: -3")
	m.champion_near(2.0)
	t.near(m.ours, 71.0, 0.0001, "the Champion within 6 of our line: -0.5 a second")
	m.god_kill_near_host()
	t.near(m.ours, 71.5, 0.0001, "a god's kill within 10 of our host: +0.5")
	for i in 100:
		m.god_kill_near_host()
	t.near(m.ours, 100.0, 0.0001, "capped at 100")

	# Fear: a fleeing crusader counts half a death while he runs and gives it back when he rallies.
	m.setup(50, 150)
	m.fled(10)
	t.near(m.theirs, 100.0 - 5.0 * m.per_crusader, 0.0001, "ten fleeing crusaders count five deaths")
	m.rallied(4)
	t.near(m.theirs, 100.0 - 3.0 * m.per_crusader, 0.0001, "four rally: two deaths back")
	m.rallied(100)
	t.near(m.theirs, 100.0, 0.0001, "never above 100")
	m.fled(2, true)
	t.near(m.ours, 100.0 - m.per_militia, 0.0001, "our own fleeing figures count half a death each too")

	# Routs: THEIRS_BREAK of C killed alone routs them; OURS_BREAK of H routs us.
	m.setup(50, 100)
	var c_need := ceili(WarMorale.THEIRS_BREAK * 100.0 - 0.0001)
	for i in c_need - 1:
		m.crusader_died()
	t.check(not m.routed_theirs(), "%d of 100 crusaders dead: not yet" % (c_need - 1))
	m.crusader_died()
	t.check(m.routed_theirs() and not m.routed_ours(), "%d of 100 dead alone routs the crusade" % c_need)
	m.setup(50, 100)
	var m_need := ceili(WarMorale.OURS_BREAK * 50.0 - 0.0001)
	for i in m_need - 1:
		m.militia_died()
	t.check(not m.routed_ours(), "%d of 50 militia dead: not yet" % (m_need - 1))
	m.militia_died()
	t.check(m.routed_ours() and not m.routed_theirs(), "%d of 50 militia dead alone routs us" % m_need)
	# A bar of ours that reads as empty is a rout: below one whole point (BL-45). Halcyon's own limit is nothing at all.
	m.setup(300, 900)
	m.ours = 1.0
	t.check(not m.routed_ours(), "one whole point left: our host stands")
	m.ours = 0.99
	t.check(m.routed_ours(), "less than a point left: routed")
	m.ours = 50.0
	m.theirs = 0.99
	t.check(not m.routed_theirs(), "Halcyon stands with less than a point")
	m.setup(39, 117)
	var need := ceili(WarMorale.THEIRS_BREAK * 117.0 - 0.0001)
	for i in need - 1:
		m.crusader_died()
	t.check(not m.routed_theirs(), "Aldermere's 117: %d dead is short" % (need - 1))
	m.crusader_died()
	t.check(m.routed_theirs(), "Aldermere's 117: %d dead routs them" % need)

	# No regeneration: a minute idle changes nothing.
	m.setup(50, 150)
	m.militia_died()
	var ours := m.ours
	for i in 1200:
		m.step(0.05)
		m.champion_near(0.0)
	t.check(m.ours == ours and m.theirs == 100.0, "no morale regenerates over 60 s idle")

	# Warnings at 40 and 20.
	m.setup(50, 150)
	m.ours = 41.0
	t.check(m.warning() == "", "41: nothing said")
	m.ours = 40.0
	t.check(m.warning() == "OUR HOST WAVERS", "40: OUR HOST WAVERS")
	m.ours = 21.0
	t.check(m.warning() == "OUR HOST WAVERS", "21: still wavering")
	m.ours = 20.0
	t.check(m.warning() == "OUR HOST WILL BREAK", "20: OUR HOST WILL BREAK")
	m.ours = 0.0
	t.check(m.routed_ours() and m.warning() == "OUR HOST WILL BREAK", "0: routed")


## CW-W9c, CW-P18, CW-P21 straight: the defection shock, the Champion's fall and the floor.
static func _defection_and_floor(t) -> void:
	var m := WarMorale.new().setup(50, 150)
	m.defection()
	t.near(m.theirs, 100.0 - WarMorale.DEFECTION_SHOCK, 0.0001, "a defection costs Halcyon the shock (10)")
	t.check(m.ours == 100.0, "a defection costs our host nothing")
	m = WarMorale.new().setup(50, 150)
	m.champion_felled()
	t.near(m.theirs, 100.0 - WarMorale.CHAMPION_FELLED, 0.0001, "the Champion's fall costs Halcyon 40")
	t.check(not m.routed_theirs(), "the Champion's fall alone breaks nothing")
	m = WarMorale.new().setup(50, 150)
	m.theirs_floor = 1.0
	for i in 40:
		m.bearer_fell()
	t.check(m.theirs == 1.0 and not m.routed_theirs(), "with the floor at 1 no blow takes Halcyon below 1 (%.2f)" % m.theirs)
	m.defection()
	m.champion_felled()
	t.check(m.theirs == 1.0, "the shock and the fall stop at the floor too")
	m.theirs_floor = 0.0
	m.bearer_fell()
	t.check(m.routed_theirs(), "the floor lifted, the next blow breaks it")


## The Great Host (CW4 5.4): a death is a share of the whole host, the share that breaks it is 35% of Halcyon's and all of ours (Battle Line, Task 10; was 80%).
static func _great_host_shares(t) -> void:
	t.check(WarMorale.THEIRS_BREAK == 0.35 and WarMorale.OURS_BREAK == 1.0, "Halcyon breaks at 35% of its host, ours with its last man")
	var m := WarMorale.new().setup(150, 600)
	t.near(m.per_crusader, 100.0 / (0.35 * 600.0), 0.0001, "a crusader's death is 100 / (0.35 x 600)")
	t.near(m.per_militia, 100.0 / 150.0, 0.0001, "a militia death is 100 / 150")
	for i in 210:
		m.crusader_died()
	t.check(m.routed_theirs(), "210 of 600 (35%) dead alone routs Halcyon")
	m.setup(150, 600)
	m.fled(100)
	t.near(m.theirs, 100.0 - 50.0 * m.per_crusader, 0.0001, "a fleeing figure is still half a death")


## One cast's deaths take at most CAST_CAP and its god-kill gift stops at GOD_KILL_CAP; two casts take twice; a blade's deaths are never capped (F6).
static func _cast_caps(t) -> void:
	var m := WarMorale.new().setup(150, 600)
	m.cast_began(1)
	for i in 80:
		m.crusader_died(1)
	t.near(m.theirs, 100.0 - WarMorale.CAST_CAP, 0.0001, "one cast killing 80 takes exactly CAST_CAP (%.2f)" % (100.0 - m.theirs))
	m.cast_began(2)
	for i in 80:
		m.crusader_died(2)
	t.near(m.theirs, 100.0 - 2.0 * WarMorale.CAST_CAP, 0.0001, "two casts take two caps")
	for i in 10:
		m.crusader_died(1)  # a lingering effect of cast 1 after cast 2 began: still cast 1's, still spent
	t.near(m.theirs, 100.0 - 2.0 * WarMorale.CAST_CAP, 0.0001, "a spent cast's later deaths take nothing")
	var before := m.theirs
	for i in 30:
		m.crusader_died()
	t.near(m.theirs, before - 30.0 * m.per_crusader, 0.0001, "deaths of the war itself (no cast) are never capped, melee and shots after a cast included")
	m.setup(150, 600)
	m.ours = 40.0
	m.cast_began(3)
	for i in 30:
		m.god_kill_near_host(3)
	t.near(m.ours, 40.0 + WarMorale.GOD_KILL_CAP, 0.0001, "the god-kill gift of one cast stops at GOD_KILL_CAP")
	m.cast_began(4)
	for i in 30:
		m.god_kill_near_host(4)
	t.near(m.ours, 40.0 + 2.0 * WarMorale.GOD_KILL_CAP, 0.0001, "a second cast gives its own")
	m.cast_began(3)
	m.crusader_died(3)
	t.near(m.theirs, 100.0 - m.per_crusader, 0.0001, "cast_began starts that cast's tally afresh")


## The lock on Halcyon's spirit (the climax, 2026-12-28): it holds at LOCK_FLOOR until it is opened, then gives way evenly; what it holds back is owed and paid as it opens (CX-5-1).
static func _the_lock(t) -> void:
	var m := WarMorale.new().setup(150, 600)
	t.check(not m.locked(), "no lock before the battle sets one")
	m.lock()
	m.lock()
	t.check(m.locked() and m.theirs_floor == WarMorale.LOCK_FLOOR and m.theirs == 100.0 and m.owed == 0.0, "locked, at 20, and a second lock is the same as one")
	for i in 400:
		m.crusader_died()
	t.near(m.theirs, 20.0, 0.0001, "deaths stop at the lock")
	for i in 600:
		m.step(0.05)
	t.check(m.theirs == 20.0 and m.theirs_floor == 20.0, "a lock nobody opens stays")
	t.near(m.owed, 400.0 * m.per_crusader - 80.0, 0.001, "and every death under it is owed")
	m.rallied(20)
	t.check(m.theirs > 20.0 and m.theirs_floor == 20.0, "men who rally raise the spirit, never the floor")
	m.crusader_died()
	m.open_lock()
	t.check(m.theirs_floor == 20.0, "opening it lowers nothing yet")
	for i in 150:
		m.step(0.05)
	t.near(m.theirs_floor, 10.0, 0.001, "7.5 s on the floor is at 10")
	m.open_lock()
	for i in 200:
		m.crusader_died()
	t.near(m.theirs, m.theirs_floor, 0.0001, "deaths take the spirit down to the floor as it is now, no lower")
	t.check(not m.routed_theirs(), "and break nothing yet")
	m.rallied(20)
	t.near(m.theirs_floor, 10.0, 0.001, "a rally does not raise the floor while it falls")
	for i in 150:
		m.step(0.05)
	t.check(m.theirs_floor == 0.0 and not m.locked(), "15 s after it was opened (a second opening changes nothing) the lock is gone")
	for i in 200:
		m.crusader_died()
	t.check(m.routed_theirs(), "and the spirit can break")

	m = WarMorale.new().setup(150, 600)
	m.lock()
	m.theirs = 20.0
	for i in 10:
		m.crusader_died()
	m.step(5.0)
	t.near(m.held, 0.0, 0.0001, "while a blow still counts the wait is not counted")
	m.open_lock()
	for i in 301:
		m.step(0.05)
	t.near(m.theirs, 20.0 - 10.0 * m.per_crusader, 0.001, "ten deaths under the lock take ten deaths' share as it opens, no more")
	m.lock()
	m.theirs = 20.0
	m.owed = 20.0
	m.step(5.0)
	t.near(m.held, 5.0, 0.0001, "with the whole of what the lock holds owed, the wait is counted")

	m = WarMorale.new().setup(150, 600)
	m.lock()
	m.theirs = 45.0
	m.champion_felled()
	t.near(m.theirs, 20.0, 0.0001, "the Champion felled at 45 under the lock leaves 20")
	t.near(m.owed, 15.0, 0.0001, "and 15 owed")
	for i in 100:
		m.step(0.05)
	t.check(m.theirs == 20.0, "nothing of it is paid while the lock holds")
	m.open_lock()
	var was := m.theirs
	var up := false
	for i in 300:
		m.step(0.05)
		up = up or m.theirs > was
		was = m.theirs
	t.near(m.theirs, 5.0, 0.0001, "15 s of opening pay the whole debt: 5 left")
	t.check(m.owed == 0.0 and not up, "once, and the bar never goes up")
	for i in 100:
		m.step(0.05)
	t.near(m.theirs, 5.0, 0.0001, "nothing more is taken after")

	m = WarMorale.new().setup(150, 600)
	m.lock()
	m.theirs = 20.0
	m.champion_felled()
	t.near(m.owed, 40.0, 0.0001, "felled with the spirit at the lock already, all his 40 are owed")
	m.open_lock()
	for i in 301:
		m.step(0.05)
	t.check(m.routed_theirs(), "and decide the battle within 15 s of the strike")

	m = WarMorale.new().setup(150, 600)
	m.lock()
	m.open_lock()
	for i in 150:
		m.step(0.05)
	m.theirs = 30.0
	m.champion_felled()
	t.near(m.theirs, 10.0, 0.001, "felled while the lock opens: down to the floor as it is now")
	for i in 160:
		m.step(0.05)
	t.check(m.routed_theirs(), "and the rest as it goes on opening")

	m = WarMorale.new().setup(150, 600)
	m.theirs = 5.0
	m.lock()
	m.crusader_died()
	t.check(m.theirs <= 5.0, "a spirit already under the floor is not lifted to it by a death (%.2f)" % m.theirs)
	m.lock()
	m.open_lock()
	m.setup(150, 600)
	t.check(not m.locked() and m.owed == 0.0 and m.theirs == 100.0, "a new battle starts with no lock and no debt")
