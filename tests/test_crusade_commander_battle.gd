extends RefCounted
## Crusade War 3 Task 9 (spec 8.1, 8.3, 8.4; CW3-31, CW3-33 to CW3-36): Halcyon's commanders in the battle. A temperament changes orders, targets and stage times and never a figure's numbers
## or a morale weight; the Marshal is CW2's battle. Headless, on the pocket world test_crusade_tools builds (the dev muster, no veterans unless a test lists some).

const TOOLS := preload("res://tests/test_crusade_tools.gd")
const WRAP := preload("res://tests/test_crusade_wrap.gd")
const DT := 0.1


static func _muster(level: int, commander: String, named := []) -> CrusadeMuster:
	return CrusadeMuster.make(CrusadeDirector.DEV_TOWN, CrusadeDirector.DEV_BELIEVERS, named.size(), level, -1, named, commander)


static func _world(level: int, commander: String, named := []) -> Dictionary:
	return TOOLS._world(level, 1, _muster(level, commander, named))


static func _fell(s: Dictionary, p: Person) -> void:
	p.deathless = Callable()
	p.deathless_all = false
	(s.field as EnemyField).kill(p, &"frenzy", Vector2.INF)


static func _labels(d: CrusadeDirector) -> PackedStringArray:
	var out := PackedStringArray()
	d._refresh_views()
	for tag in d.tags():
		out.append(tag.label)
	return out


static func _has_label(d: CrusadeDirector, prefix: String) -> bool:
	for l in _labels(d):
		if l.begins_with(prefix):
			return true
	return false


## Every figure's numbers in a long string: health, blow scale, reach, pace, in squad order.
static func _stats(d: CrusadeDirector) -> String:
	var out := PackedStringArray()
	for sq in d.halcyon + d.ours:
		for p in sq.members():
			out.append("%.3f/%.3f/%.3f/%.3f/%.3f" % [p.health, p.blow_scale, p.fight_reach, p.pace, p.fight_swing])
	return "|".join(out)


static func _positions(d: CrusadeDirector) -> String:
	var out := PackedStringArray()
	for sq in d.halcyon + d.ours:
		for p in sq.members():
			out.append("%.2f,%.2f" % [p.ground_pos.x, p.ground_pos.y])
	return "|".join(out)


static func run(t) -> void:
	_marshal(t)
	_zealot(t)
	_siege(t)
	_hunter(t)
	_numbers_equal(t)
	_none_loses(t)


static func _marshal(t) -> void:
	var a := _world(3, "marshal")
	var b := _world(3, "nonsense")  # (a name that is no temperament is the Marshal)
	TOOLS._go(a, 100.0)
	TOOLS._go(b, 100.0)
	t.check(_positions(a.d) == _positions(b.d), "the Marshal's battle is the default battle: every figure where the other stands at 100 s")
	var d: CrusadeDirector = a.d
	t.check(d.commander() == "marshal" and d._escorts.is_empty() and d._held.is_empty() and d._hunted.is_empty() and not d._siege_done, "the Marshal escorts, holds and hunts nothing")
	t.check(not _has_label(d, "EARLY") and not _has_label(d, "ESCORT") and not _has_label(d, "SIEGE") and not _has_label(d, "HUNTERS"), "the Marshal shows no commander tag")
	t.check(is_equal_approx(d._second_at, CrusadeDirector.SECOND_WAVE_AT) and d.catapult != null and d.catapult.wall_every == WarCatapult.WALL_EVERY, "his wave 2 leaves at 84 s and his stones keep the rota of two")
	TOOLS._done(a)
	TOOLS._done(b)


static func _zealot(t) -> void:
	var s := _world(5, "zealot")
	var d: CrusadeDirector = s.d
	t.check(d.commander() == "zealot" and is_equal_approx(d._second_at, 70.0), "the Zealot's wave 2 is at 70 s")
	t.check(s.banners.any(func(b: String) -> bool: return b.contains("ZEALOT")), "the start names the Zealot (a banner, so it is seen)")
	TOOLS._go(s, 61.0)
	t.check(not d._told.has(1) and not d._stage.has("second"), "no horn before 62 s")
	TOOLS._go(s, 1.5)
	t.check(d._told.has(1) and s.banners.has(CrusadeDirector.BANNER_DUST_ZEALOT), "the horn and its banner sound at 62 s (8 s before wave 2)")
	t.check(not d._stage.has("second"), "wave 2 has not left yet")
	var seen := {}
	TOOLS._go(s, 8.0, func() -> void:
		for l in _labels(d):
			if l.begins_with("EARLY CHARGE "):
				seen[int(l.trim_prefix("EARLY CHARGE "))] = true)
	t.check(d._stage.has("second"), "wave 2 leaves at 70 s")
	t.check(seen.size() >= 5 and seen.keys().max() <= 10 and seen.keys().min() >= 1, "EARLY CHARGE counts down in whole seconds from 10 to 1 (%s)" % [seen.keys()])
	t.check(d.tower != null and d.catapult != null, "the tower and the catapult leave with the early wave")
	var charging := 0
	var halts := 0
	for key: Variant in d._routes.keys():
		var r: Dictionary = d._routes[key]
		var role := String(d._role[key.members()[0] if key is WarBattalion else key])
		if role == "line" or role == "hold":
			halts += 1
			charging += 1 if int(r.then) == WarSquad.Order.CHARGE else 0
	t.check(halts > 0 and charging == halts, "every foot block's road ends at the charge, no halt short (%d of %d)" % [charging, halts])
	# the late push waits 10 s
	var pushed := _push_after(d, 11.0)
	t.check(pushed, "a standoff of 11 s sends the Zealot's host at the line")
	TOOLS._done(s)
	var m := _world(5, "marshal")
	TOOLS._go(m, CrusadeDirector.SECOND_WAVE_AT + 1.0)
	t.check(not _push_after(m.d, 11.0), "the Marshal waits the full 20 s")
	TOOLS._done(m)
	# the flagellants lead each wave
	var v := _world(5, "zealot")
	TOOLS._go(v, 70.5)
	var first_vanguard := INF
	var first_other := INF
	for sq in v.d.halcyon:
		var mover: Variant = v.d._mover(sq)
		if v.d._wave.get(sq, -1) != 1 or not v.d._routes.has(mover):
			continue
		var live := bool(v.d._routes[mover].live)
		var go := float(v.d._go_at.get(mover, 70.0 if live else INF))
		if String(v.d._role[sq]) == "vanguard":
			first_vanguard = minf(first_vanguard, go)
		else:
			first_other = minf(first_other, go)
	t.check(first_vanguard <= first_other, "the flagellants set out first (%.1f against %.1f)" % [first_vanguard, first_other])
	TOOLS._done(v)


## Idles the battle `idle` seconds, then asks the push: whether any holding squad now has the charge order.
static func _push_after(d: CrusadeDirector, idle: float) -> bool:
	d._last_engage = d.elapsed - idle
	d._last_push = d.elapsed - idle - 1.0
	var at := d.elapsed
	d._push()
	return is_equal_approx(d._last_push, at)


static func _siege(t) -> void:
	var s := _world(5, "siege")
	var d: CrusadeDirector = s.d
	t.check(d.commander() == "siege", "the Siege-master leads")
	t.check(not d._escorts.is_empty() and d._escorts.values().all(func(e: Variant) -> bool: return e == d.ram), "wave 1's first footmen block is the ram's escort")
	TOOLS._go(s, 35.0)
	var worst := 0.0
	for sq: WarSquad in d._escorts.keys():
		worst = maxf(worst, sq.lead().distance_to(d.ram.ground_pos))
	t.check(worst <= 6.0, "the escorts walk with the ram (%.1f from it)" % worst)
	t.check(_has_label(d, "ESCORT"), "the escorts carry an ESCORT tag")
	# the hold: no mover of the host passes its halt before an engine strikes or 30 s
	var closest := INF
	var front: Vector2 = d._anchors.line
	TOOLS._go(s, 40.0, func() -> void:
		if d._siege_done:
			return
		for key: Variant in d._routes.keys():
			if not bool((d._routes[key] as Dictionary).get("hold", false)):
				continue
			closest = minf(closest, (key.lead() - front).dot(d._anchors.facing) if key.alive() > 0 else INF))
	t.check(closest >= 8.0, "no held block comes within 8 of our front rank before the release (%.1f)" % closest)
	t.check(d._held.size() > 0 or d._siege_done, "blocks halt at the siege's hold")
	if d._siege_clock >= 0.0 and not d._siege_done:
		t.check(_has_label(d, "SIEGE HOLDS "), "SIEGE HOLDS counts while the host waits")
	TOOLS._go(s, 40.0)
	t.check(d._siege_done, "the wait is over by the cap (the clock began at %.1f s)" % d._siege_clock)
	t.check(d._siege_clock < 0.0 or d.elapsed - d._siege_clock >= WarCommander.SIEGE_WAIT or d._stones >= 2 or d._gate < WarRam.GATE_BLOWS, "it ended by an engine or by SIEGE_WAIT")
	TOOLS._done(s)
	# a strike ends it at once
	var e := _world(5, "siege")
	var ed: CrusadeDirector = e.d
	TOOLS._go(e, 50.0)
	var waiting := not ed._siege_done
	ed._on_gate_struck(0)
	t.check(not waiting or ed._siege_done, "the first ram blow ends the hold")
	TOOLS._done(e)
	# the engine pair: the tower's escort comes with wave 2, the catapult throws every stone at the wall
	var p := _world(5, "siege")
	var pd: CrusadeDirector = p.d
	TOOLS._go(p, CrusadeDirector.SECOND_WAVE_AT + 1.0)
	var tower_escorts := 0
	for sq: WarSquad in pd._escorts.keys():
		tower_escorts += 1 if pd._escorts[sq] == pd.tower else 0
	t.check(pd.tower != null and tower_escorts > 0, "a pike block walks with the tower")
	t.check(pd.catapult != null and pd.catapult.wall_every == 1, "the catapult throws every stone at the wall while archers stand there")
	TOOLS._done(p)
	# the hold ends at the cap with no engine at all (level 1: only the ram, wrecked at once)
	var n := _world(1, "siege")
	var nd: CrusadeDirector = n.d
	TOOLS._wreck_ram(nd)
	var st := {"halted": false, "done_at": -1.0}
	TOOLS._go(n, 240.0, func() -> void:
		st.halted = st.halted or not nd._held.is_empty()
		if nd._siege_done and float(st.done_at) < 0.0:
			st.done_at = nd.elapsed)
	var waited: float = float(st.done_at) - nd._siege_clock
	t.check(st.halted, "with the ram wrecked a block still halted before our line (the hold began)")
	t.check(nd._siege_done and nd._stones == 0 and nd._siege_clock >= 0.0 and waited >= WarCommander.SIEGE_WAIT - 0.5,
		"the hold ended by the wait alone: %.1f s after the first halt (the cap %.0f)" % [waited, WarCommander.SIEGE_WAIT])
	TOOLS._done(n)


static func _named(count: int) -> Array:
	var out := []
	for i in count:
		out.append({"id": i, "kills": 12 - i * 5, "battles": 3})
	return out


static func _hunter(t) -> void:
	var s := _world(4, "hunter", _named(3))
	var d: CrusadeDirector = s.d
	t.check(d.commander() == "hunter" and d._quarry_named.size() == 3, "the Hunter has our three named veterans by rank")
	t.check(d._quarry() == d.prophet, "the Prophet is the first quarry")
	var ranks: Array = d._quarry_named.map(func(q: Dictionary) -> int: return int(q.rank))
	t.check(ranks[0] >= ranks[1] and ranks[1] >= ranks[2], "the named follow by rank (%s)" % [ranks])
	var named_ok := true
	for q: Dictionary in d._quarry_named:
		var id := -1
		for sq in d.ours:
			if sq.named.has(q.p):
				id = int(sq.named[q.p])
		named_ok = named_ok and id >= 0 and String(q.name) != "" and d.named_name(id) == String(q.name)
	t.check(named_ok, "each quarry is the figure carrying a named veteran's name, and keeps that name")
	# crossbows prefer the quarry
	var near: Person = d.prophet
	t.check(d._prefer_crossbow(near) < d._prefer_crossbow(d._quarry_named[0].p) + 1 and d._prefer_crossbow(near) == -1 and d._prefer_crossbow(d._quarry_named[1].p) == -1, "crossbows prefer the Prophet and the named")
	# the riders run for the Prophet, then the named by rank
	t.check(d._rider_goal().distance_to(d.prophet.ground_pos) < 0.01, "the riders ride at the Prophet first")
	_fell(s, d.prophet)
	var q := d._quarry()
	t.check(q != d.prophet and q == d._quarry_named[0].p, "with the Prophet down the best-ranked named veteran is the quarry")
	TOOLS._done(s)
	# the party at wave 3
	var h := _world(4, "hunter", _named(3))
	var hd: CrusadeDirector = h.d
	WRAP._hardy(hd)  # (with no god our host may break before wave 3: here it stands)
	while not hd.third_wave_out() and hd.elapsed < CrusadeDirector.KNIGHTS_AT + 3.0:
		TOOLS._go(h, 0.5)
	TOOLS._go(h, 3.0)  # (3 s after it sets out, whether his spirit or the clock called it: they are still on their way)
	var guard_hunting := false
	for sq in hd.halcyon:
		if String(hd._role[sq]) == "guard" and hd._hunted.has(sq):
			guard_hunting = true
	t.check(guard_hunting, "the guard joins the hunt at wave 3")
	t.check(_has_label(hd, "HUNTERS - "), "the HUNTERS tag names the quarry (%s)" % [_labels(hd)])
	var knights_to_prophet := false
	for sq in hd.halcyon:
		if String(hd._role[sq]) == "flank" and sq.alive() > 0 and hd._routes.has(sq) and hd._routes[sq].to is Callable:
			knights_to_prophet = ((hd._routes[sq].to as Callable).call() as Vector2).distance_to(hd.prophet.ground_pos) < 0.01
	t.check(knights_to_prophet, "the knights' charge point is the Prophet")
	TOOLS._done(h)
	# no named, no Prophet: CW2's targets
	var f := _world(4, "hunter")
	var fd: CrusadeDirector = f.d
	_fell(f, fd.prophet)
	t.check(fd._quarry() == null and fd._rider_goal() != Vector2.INF, "with no one to hunt the party falls back to CW2's targets")
	TOOLS._done(f)


## Every figure's numbers and the morale arithmetic are equal under all four commanders.
static func _numbers_equal(t) -> void:
	var base := ""
	var all_equal := true
	for id in WarCommander.IDS:
		var s := _world(5, id, _named(2))
		var d: CrusadeDirector = s.d
		var sig := _stats(d)  # (as the battle is set: a blow's scale also moves with a block's rank lean once the line closes, which is the line's own rule, not a temperament's)
		if base == "":
			base = sig
		elif sig != base:
			all_equal = false
			var a := base.split("|")
			var b := sig.split("|")
			for i in mini(a.size(), b.size()):
				if a[i] != b[i]:
					print("DIFF %s figure %d: %s vs %s (of %d, %d)" % [id, i, a[i], b[i], a.size(), b.size()])
					break
		t.check(is_equal_approx(d.morale.ours, WarMorale.START) and is_equal_approx(d.morale.theirs, WarMorale.START), "%s: both morale bars start full" % id)
		TOOLS._done(s)
	t.check(all_equal, "health, blow, reach, swing and pace of every figure are equal under the four commanders")
	var weights := WarCommander.plan("zealot").keys()
	t.check(not weights.has("health") and not weights.has("blow") and not weights.has("morale"), "no plan knob is a figure's number or a morale weight")


## None cast: every temperament loses (the gate breaks, or dawn is never the win).
static func _none_loses(t) -> void:
	for id in ["zealot", "siege", "hunter"]:
		var s := _world(3, id)
		var d: CrusadeDirector = s.d
		TOOLS._go(s, 300.0)
		t.check(d.phase == CrusadeDirector.Phase.LOST, "%s: doing nothing loses (%s at %.0f s)" % [id, str(d.phase), d.elapsed])
		TOOLS._done(s)
