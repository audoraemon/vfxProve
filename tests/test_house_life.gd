extends RefCounted
## House Life Task 4 (Track C) (docs/superpowers/plans/2026-12-01-kak-house-life.md; spec sections 4 and 5): the HouseLife core.
## Driven by setting night_indoors on residents, then stepping HouseLife (which steps the registry): the smoke level per state, the
## windows lit (house_lit), the shadow on a full house, the door (opening, a dead family's ajar, a fled family's wide open), the
## frightened shelter's fast flicker, the full cathedral, the trapped ruin's dust, fear at night (dark, one candle, back a window at
## a time, never faster than 3 changes a second) and by day (the smoke thins), a house destroyed and restored, the window pools,
## the DAY windows, and CURRENT (no field set). HouseLife.moving is off headless: this suite turns it on and restores it.

const Reg := preload("res://tests/test_house_registry.gd")
const DT := 0.05


static func run(t) -> void:
	var was_on := HouseLife.on
	var was_moving := HouseLife.moving
	HouseLife.on = true
	HouseLife.moving = true
	_smoke_puffs(t)
	_night(t)
	_day(t)
	_current(t)
	HouseLife.moving = was_moving
	HouseLife.on = was_on


## Steps `life` for `secs` in DT steps.
static func _run(life: HouseLife, secs: float) -> void:
	for i in int(roundf(secs / DT)):
		life.step(DT)


## Steps until `cond` holds (at most `cap` seconds): the seconds it took, or -1.
static func _until(life: HouseLife, cond: Callable, cap: float) -> float:
	var tt := 0.0
	while tt <= cap:
		if cond.call():
			return tt
		life.step(DT)
		tt += DT
	return -1.0


static func _put_in(fam: Array[Person], n: int) -> void:
	for i in fam.size():
		fam[i].night_indoors = i < n


## A dwelling (not a shelter) with a family of four: the fullest one, topped up by adopting farmers moved to its front.
static func _family_of_four(reg: HouseRegistry, crowd: Crowd) -> Structure:
	var best: Structure = null
	for s in reg.houses():
		var n := reg.residents(s).size()
		if reg.is_dwelling(s) and not reg.is_shelter(s) and n >= 1 and n <= 4 \
				and (best == null or n > reg.residents(best).size()):
			best = s
	if best == null:
		return null
	var front := Vector2(best.center().x, best.footprint.end.y + HouseRegistry.FRONT)
	for p in crowd.citizens:
		if reg.residents(best).size() >= 4:
			break
		if reg.house_of(p) == null and p.profile.role == CitizenProfile.Role.FARMER:
			p.profile.home = front
			reg.adopt(p)
	return best if reg.residents(best).size() == 4 else null


## Another lived-in dwelling (not a shelter, not in `skip`) with at least `n` residents.
static func _other(reg: HouseRegistry, skip: Array, n: int) -> Structure:
	for s in reg.houses():
		if reg.is_dwelling(s) and not reg.is_shelter(s) and not skip.has(s) and reg.residents(s).size() >= n:
			return s
	return null


static func _smoke_puffs(t) -> void:
	t.check(ChimneySmoke.puffs_for(-1, true) == ChimneySmoke.TALL_PUFFS and ChimneySmoke.puffs_for(-1, false) == ChimneySmoke.PUFFS,
		"smoke: no level (CURRENT, or a house HouseLife leaves alone) draws today's plume")
	t.check(ChimneySmoke.puffs_for(0, true) == 0 and ChimneySmoke.puffs_for(1, true) == 2
		and ChimneySmoke.puffs_for(2, true) == ChimneySmoke.NORMAL_PUFFS and ChimneySmoke.puffs_for(3, true) == ChimneySmoke.TALL_PUFFS,
		"smoke: level 0 none, 1 thin (2 puffs), 2 normal, 3 thick (the tall puffs)")
	t.check(ChimneySmoke.NORMAL_PUFFS > 2 and ChimneySmoke.NORMAL_PUFFS < ChimneySmoke.TALL_PUFFS, "normal sits between thin and thick")


static func _night(t) -> void:
	var w := Reg._world(Town.Look.NIGHT)
	var crowd: Crowd = w.crowd
	var town: Town = w.town
	var env: EnvironmentField = w.env
	var life := town.house_life
	var reg := crowd.houses
	t.check(life != null and reg != null, "NIGHT: a HouseLife over the registry")
	if life == null or reg == null:
		Reg._done(w)
		return
	var a := _family_of_four(reg, crowd)
	t.check(a != null, "a family of four exists")
	if a == null:
		Reg._done(w)
		return
	var fam := reg.residents(a)
	a.house_slots = 4

	# Smoke and windows by state.
	var smoke_of := {0: 0, 1: 1, 2: 2, 4: 3}
	var state_of := {0: HouseRegistry.State.EMPTY, 1: HouseRegistry.State.FEW, 2: HouseRegistry.State.HALF, 4: HouseRegistry.State.FULL}
	for n: int in [0, 1, 2, 4]:
		_put_in(fam, n)
		_run(life, 0.5)
		t.check(reg.state(a) == state_of[n] and town.smoke.level_of(a) == smoke_of[n],
			"%d of 4 in: smoke level %d (got %d)" % [n, smoke_of[n], town.smoke.level_of(a)])
		t.check(a.house_lit == reg.lit(a, a.house_slots), "%d of 4 in: house_lit == registry.lit (%d, %d)" % [n, a.house_lit, reg.lit(a, 4)])
	t.check(a.house_day == false, "NIGHT: house_day is false")
	a.house_slots = 0
	_run(life, 0.5)
	t.check(HouseLife.slots_of(a) == HouseLife.DEFAULT_SLOTS and a.house_lit == reg.lit(a, HouseLife.DEFAULT_SLOTS),
		"slots not known yet (house_slots 0): lit over DEFAULT_SLOTS (%d)" % a.house_lit)
	a.house_slots = 4
	_run(life, 0.5)

	# Shadow: only when FULL, start to start within SHADOW_EVERY.
	var starts: Array[float] = []
	var prev := a.house_shadow
	var tt := 0.0
	var in_range := true
	for i in int(40.0 / DT):
		life.step(DT)
		tt += DT
		if a.house_shadow >= 0.0 and prev < 0.0:
			starts.append(tt)
		in_range = in_range and a.house_shadow <= 1.0
		prev = a.house_shadow
	var gaps_ok := starts.size() >= 3
	for i in range(1, starts.size()):
		var g := starts[i] - starts[i - 1]
		gaps_ok = gaps_ok and g >= HouseLife.SHADOW_EVERY.x - DT * 1.5 and g <= HouseLife.SHADOW_EVERY.y + DT * 1.5
	t.check(gaps_ok and in_range, "FULL: a shadow sweeps a window every SHADOW_EVERY (%s)" % [starts])
	_put_in(fam, 3)
	_run(life, 2.0)  # the next poll sees HALF; a sweep under way ends
	var shadow_seen := false
	for i in int(15.0 / DT):
		life.step(DT)
		shadow_seen = shadow_seen or a.house_shadow >= 0.0
	t.check(reg.state(a) == HouseRegistry.State.HALF and not shadow_seen and a.house_shadow == -1.0, "HALF: no shadow")

	# Door: opening for DOOR_OPEN after went_in and after came_out, then shut.
	_put_in(fam, 0)
	_run(life, 2.0)
	t.check(a.house_door == 0, "nobody going in or out: the door is shut")
	fam[0].night_indoors = true
	var opened := _until(life, func() -> bool: return a.house_door == 3, 1.0)
	var open_for := _until(life, func() -> bool: return a.house_door == 0, 2.0)
	t.check(opened >= 0.0 and absf(open_for - HouseLife.DOOR_OPEN) <= DT * 1.5,
		"went_in: the door opens (3) for DOOR_OPEN (%.2f s after %.2f s), then shuts" % [open_for, opened])
	fam[0].night_indoors = false
	opened = _until(life, func() -> bool: return a.house_door == 3, 1.0)
	open_for = _until(life, func() -> bool: return a.house_door == 0, 2.0)
	t.check(opened >= 0.0 and absf(open_for - HouseLife.DOOR_OPEN) <= DT * 1.5, "came_out: the same (%.2f s)" % open_for)

	# A family that died, one that fled, one trapped under its ruin.
	var dead := _other(reg, [a], 1)
	var fled := _other(reg, [a, dead], 2)
	var ruin := _other(reg, [a, dead, fled], 2)
	t.check(dead != null and fled != null and ruin != null, "three more lived-in dwellings")
	if dead == null or fled == null or ruin == null:
		Reg._done(w)
		return
	var dead_fam := reg.residents(dead)
	_put_in(dead_fam, dead_fam.size())
	_run(life, 0.5)
	for p in dead_fam:
		(w.field as EnemyField).kill(p, &"test")
	_run(life, 0.5)
	t.check(reg.state(dead) == HouseRegistry.State.DEAD and dead.house_door == 1 and dead.house_lit == 0
		and town.smoke.level_of(dead) == 0, "DEAD: door ajar (1), no window, no smoke")
	for p in reg.residents(fled):
		(w.field as EnemyField).remove(p)
		crowd.escape(p)
	_run(life, 0.5)
	t.check(reg.state(fled) == HouseRegistry.State.FLED and fled.house_door == 2 and fled.house_lit == 0
		and town.smoke.level_of(fled) == 0, "FLED: door wide open (2), no window, no smoke")
	# Review 2026-12-03: at zoom 0.5 the ajar slit is at least 2 screen px wide and the wide-open door twice that, both taller
	# than the 0.6 s opening's slit, so the dead and the fled can be told from an empty house and from each other.
	t.check(HouseLife.DOOR_W[1] * 0.5 >= 2.0 and HouseLife.DOOR_W[2] >= 2 * HouseLife.DOOR_W[1]
		and HouseLife.DOOR_H[1] > HouseLife.DOOR_H[3] and HouseLife.DOOR_H[2] > HouseLife.DOOR_H[3],
		"doors read at zoom 0.5: ajar %d px, wide open %d px (opening %d px)" % [HouseLife.DOOR_W[1], HouseLife.DOOR_W[2], HouseLife.DOOR_W[3]])

	# Trapped: dust puffs at DUST_EVERY while someone is trapped under the ruin.
	var ruin_fam := reg.residents(ruin)
	_put_in(ruin_fam, 1)
	_run(life, 0.5)
	ruin.destroy(ruin.center(), &"fire")
	_run(life, 0.5)
	t.check(ruin.house_lit == 0 and ruin.house_door == 0, "a ruin: no window, no door")
	var clock := [0.0]
	var puffs: Array[float] = []
	var on_puff := func(s: Structure, _at: Vector2) -> void:
		if s == ruin:
			puffs.append(clock[0])
	life.dust_puffed.connect(on_puff)
	var entry := {"p": ruin_fam[1], "left": 999.0, "site": ruin}
	crowd.rescue.trapped.append(entry)
	for i in int(10.0 / DT):
		life.step(DT)
		clock[0] += DT
	var dust_ok := puffs.size() >= 4 and puffs[0] <= 1.0 / HouseRegistry.HZ + DT * 1.5
	for i in range(1, puffs.size()):
		var g := puffs[i] - puffs[i - 1]
		dust_ok = dust_ok and g >= HouseLife.DUST_EVERY.x - DT * 1.5 and g <= HouseLife.DUST_EVERY.y + DT * 1.5
	t.check(dust_ok, "trapped: dust puffs every DUST_EVERY (%s)" % [puffs])
	t.check(life.dust_count() > 0, "the puffs are drawn while they rise")
	crowd.rescue.trapped.erase(entry)
	_run(life, 0.5)
	var n_puffs := puffs.size()
	_run(life, 5.0)
	t.check(puffs.size() == n_puffs, "nobody trapped: the dust stops")
	life.dust_puffed.disconnect(on_puff)

	# Restore: a ruin returns to its live state; a dead family stays dead.
	ruin.house_slots = 4
	ruin.restore()
	_run(life, 0.5)
	t.check(not ruin.destroyed and ruin.house_lit == reg.lit(ruin, 4) and ruin.house_lit > 0
		and town.smoke.level_of(ruin) == int(reg.state(ruin)),
		"restored: the house shows who is in it again (lit %d, smoke %d)" % [ruin.house_lit, town.smoke.level_of(ruin)])
	dead.destroy(dead.center(), &"fire")
	_run(life, 0.5)
	dead.restore()
	_run(life, 0.5)
	t.check(reg.state(dead) == HouseRegistry.State.DEAD and dead.house_door == 1 and dead.house_lit == 0
		and town.smoke.level_of(dead) == 0, "a dead family's house rebuilt stays DEAD")

	# The frightened shelter and the full cathedral.
	var temple: Structure = null
	for s in reg.houses():
		if s.role == &"temple":
			temple = s
	t.check(temple != null, "the cathedral is a shelter")
	if temple != null:
		var cap := reg.capacity(temple)
		var need := ceili(cap * HouseLife.CATHEDRAL_FULL)
		var skip := {}
		for s in [a, dead, fled, ruin]:
			for p in reg.residents(s):
				skip[p] = true
		var sent: Array[Person] = []
		var send := func(n: int) -> void:
			for p in crowd.citizens:
				if sent.size() >= n:
					break
				if not is_instance_valid(p) or not p.is_alive() or p.inside or skip.has(p) or p.night_indoors or sent.has(p):
					continue
				if crowd.shelters.send_in(p, temple):
					p.ground_pos = p.shelter_door
					p._goal = Vector2.INF
					sent.append(p)
			crowd.shelters.step(1.0)
		send.call(need - 1)
		_run(life, 0.5)
		t.check(crowd.shelters.occupants(temple) == need - 1 and temple.house_boost == 0.0,
			"the cathedral under %d%% full: no boost (%d of %d)" % [int(HouseLife.CATHEDRAL_FULL * 100), reg.inside(temple), cap])
		send.call(need)
		_run(life, 0.5)
		t.check(reg.inside(temple) >= need and temple.house_boost > 0.0 and temple.house_lit == HouseLife.slots_of(temple),
			"the cathedral %d%% full: boosted, every slot lit (%d in, lit %d)" % [int(HouseLife.CATHEDRAL_FULL * 100), reg.inside(temple),
				temple.house_lit])
		t.check(not temple.house_fast, "sent in calm: no fast flicker")
		var scared: Person = sent[0] if not sent.is_empty() else null
		if scared != null:
			crowd.shelters._calm.erase(scared.get_instance_id())
			_run(life, 0.5)
			t.check(reg.frightened(temple) and temple.house_fast, "a frightened one inside: the windows flicker fast")
			crowd.shelters._calm[scared.get_instance_id()] = true
			_run(life, 0.5)
			t.check(not reg.frightened(temple) and not temple.house_fast, "calm again: the flicker slows")

	# Fear at night: dark for FEAR_DARK, one candle for FEAR_CANDLE, then a window more every FEAR_RETURN_STEP.
	_put_in(fam, 4)
	_run(life, 1.0)
	t.check(a.house_lit == 4, "the family of four all in: 4 lit")
	var p0 := reg.door_point(a) + Vector2(0.0, 3.0)
	var far: Structure = null
	for s in reg.houses():
		if reg.is_dwelling(s) and not reg.is_shelter(s) and reg.residents(s).size() >= 1 and not [dead, fled, ruin, a].has(s) \
				and _gap(s, p0) > 1.0 + HouseLife.FEAR_REACH + 1.0:
			far = s
			break
	if far != null:
		far.house_slots = 2
		_put_in(reg.residents(far), 1)
		_run(life, 1.0)
	var far_lit := far.house_lit if far != null else -1
	var pts: Array[Vector2] = [p0]
	crowd.danger_landed.emit("test", pts, 1.0)
	var lits: Array[int] = []
	var fears: Array[float] = []
	var far_same := true
	for i in int(8.0 / DT):
		life.step(DT)
		lits.append(a.house_lit)
		fears.append(a.house_fear)
		if far != null:
			far_same = far_same and far.house_lit == far_lit
	var dark := 0
	while dark < lits.size() and lits[dark] == 0:
		dark += 1
	var candle := 0
	while dark + candle < lits.size() and lits[dark + candle] == 1:
		candle += 1
	var dark_s := dark * DT
	var candle_s := candle * DT
	t.check(lits[0] == 0 and fears[0] == 1.0, "a power lands near: the windows go dark at once (fear %.2f)" % fears[0])
	t.check(dark_s >= HouseLife.FEAR_DARK.x - DT and dark_s <= HouseLife.FEAR_DARK.y + DT,
		"dark for FEAR_DARK (%.2f s)" % dark_s)
	t.check(absf(candle_s - HouseLife.FEAR_CANDLE) <= DT * 1.5, "then one candle for FEAR_CANDLE (%.2f s)" % candle_s)
	var changes: Array[int] = []
	for i in range(1, lits.size()):
		if lits[i] != lits[i - 1]:
			changes.append(i)
	var steps_ok := true
	var rate_ok := true
	for i in range(1, changes.size()):
		rate_ok = rate_ok and (changes[i] - changes[i - 1]) * DT >= 1.0 / 3.0 - 0.001
		steps_ok = steps_ok and lits[changes[i]] == lits[changes[i] - 1] + 1
	var ramp_ok := changes.size() >= 3
	for i in range(2, changes.size()):
		ramp_ok = ramp_ok and absf((changes[i] - changes[i - 1]) * DT - HouseLife.FEAR_RETURN_STEP) <= DT * 1.5
	t.check(steps_ok and ramp_ok and lits[lits.size() - 1] == 4,
		"then back a window every FEAR_RETURN_STEP to the true count (%s)" % [_compact(lits)])
	t.check(rate_ok, "no window change faster than 3 a second")
	t.check(far == null or far_same, "a house beyond the danger's radius + FEAR_REACH keeps its windows")
	t.check(a.house_fear == 0.0, "the fear is over")

	# Pools: alpha follows lit / slots, 0 when empty.
	var pools: TownPools = null
	for n in town.look_nodes():
		if n is TownPools:
			pools = n
	t.check(pools != null, "NIGHT has the light map")
	if pools != null:
		var ph: Structure = null
		for s in [a] + reg.houses():
			if reg.is_dwelling(s) and not reg.is_shelter(s) and reg.residents(s).size() >= 2 and pools.pool_of(s) >= 0 \
					and not [dead, fled, ruin].has(s):
				ph = s
				break
		t.check(ph != null, "a lived-in dwelling with a window pool")
		if ph != null:
			var i := pools.pool_of(ph)
			var base: float = pools._pools[i].alpha
			var pf := reg.residents(ph)
			ph.house_slots = 4
			_put_in(pf, 0)
			_run(life, 1.0)
			pools._refresh(true)
			t.check(ph.house_lit == 0 and pools.pool_alpha(i) == 0.0, "empty: its pool is out")
			_put_in(pf, 1)
			_run(life, 1.0)
			pools._refresh(true)
			var share := float(ph.house_lit) / 4.0
			t.check(ph.house_lit > 0 and share < 1.0 and absf(pools.pool_alpha(i) - base * share) < 0.001,
				"partly lit: the pool's alpha is lit / slots of its strength (%.3f of %.3f)" % [pools.pool_alpha(i), base])
			_put_in(pf, pf.size())
			_run(life, 1.0)
			pools._refresh(true)
			t.check(absf(pools.pool_alpha(i) - base) < 0.001, "all lit: full strength")
			ph.house_lit = -1
			pools._refresh(true)
			t.check(absf(pools.pool_alpha(i) - base) < 0.001, "house_lit -1 (as today): full strength")

	# Torn down mid-life: nothing stale.
	town.teardown()
	t.check(town.house_life == null and crowd.houses == null, "teardown frees HouseLife and the registry")
	Reg._done(w)


static func _gap(s: Structure, g: Vector2) -> float:
	var q := Vector2(clampf(g.x, s.footprint.position.x, s.footprint.end.x), clampf(g.y, s.footprint.position.y, s.footprint.end.y))
	return q.distance_to(g)


static func _compact(a: Array[int]) -> String:
	var out := []
	var last := -99
	for v in a:
		if v != last:
			out.append(v)
			last = v
	return str(out)


static func _day(t) -> void:
	var w := Reg._world(Town.Look.DAY)
	var crowd: Crowd = w.crowd
	var town: Town = w.town
	var life := town.house_life
	var reg := crowd.houses
	if life == null or reg == null:
		t.check(false, "DAY: a HouseLife over the registry")
		Reg._done(w)
		return
	var a := _family_of_four(reg, crowd)
	t.check(a != null, "DAY: a family of four")
	if a == null:
		Reg._done(w)
		return
	var fam := reg.residents(a)
	a.house_slots = 4
	_put_in(fam, 4)
	_run(life, 1.0)
	var day_all := true
	for s in reg.houses():
		day_all = day_all and s.house_day
	t.check(day_all, "DAY: every house's windows are the faint day ones (house_day)")
	t.check(town.smoke.level_of(a) == 3 and a.house_lit == 4, "DAY: full house, thick smoke, 4 lit")
	var pts: Array[Vector2] = [reg.door_point(a) + Vector2(0.0, 2.0)]
	crowd.danger_landed.emit("test", pts, 1.0)
	life.step(DT)
	var thin_start := town.smoke.level_of(a)
	var lit_kept := a.house_lit == 4 and a.house_fear == 0.0
	_run(life, HouseLife.FEAR_DARK.x + HouseLife.FEAR_CANDLE - 0.2)
	var thin_late := town.smoke.level_of(a)
	lit_kept = lit_kept and a.house_lit == 4
	_run(life, HouseLife.FEAR_DARK.y - HouseLife.FEAR_DARK.x + 0.4)
	t.check(thin_start == 2 and thin_late == 2 and town.smoke.level_of(a) == 3,
		"DAY fear: the smoke thins a level for the dark and the candle, then comes back (%d, %d, %d)"
			% [thin_start, thin_late, town.smoke.level_of(a)])
	t.check(lit_kept, "DAY fear: the windows keep their count")
	Reg._done(w)


static func _current(t) -> void:
	var w := Reg._world(Town.Look.CURRENT)
	var untouched := true
	for s in (w.env as EnvironmentField).structures():
		untouched = untouched and s.house_lit == -1 and s.house_shadow == -1.0 and s.house_door == 0 and not s.house_day \
			and s.house_fear == 0.0 and s.house_boost == 0.0 and not s.house_fast
	t.check((w.town as Town).house_life == null and untouched and (w.town as Town).smoke.levels.is_empty(),
		"CURRENT: no HouseLife, no house_* field set, no smoke level")
	Reg._done(w)
