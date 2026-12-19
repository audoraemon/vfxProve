extends RefCounted
## The speed audit (Crusade War 3 Task 1, spec 3.1 and 12): over a whole headless battle nobody on the War Field outruns his block. Every living foot figure of a squad goes
## at most 1.2 x his lead's speed over any one-second window (a routed squad: ROUT_MULT x the march speed, plus 5%); riders at most GALLOP_MULT x their gallop; crews and
## guards at most CREW_CAP x their lead's speed. A window is skipped only for a figure the code set down in it (Person.warps: wrap_to, a block forming, a slot lock, a ring-apart); contact
## windows are kept. The lead's speed counts at most at what WarPace allows it (march, or CHARGE_MULT x on a foot charge), so a lead that sprints cannot carry its block with it. Levels 1, 5
## and 7, DAY and NIGHT. Nothing here casts a power, so no panic is exempt. A canary runs one battle with CW2's charge put back and expects the audit to fail.

const CD := preload("res://tests/test_crusade_director.gd")
const LEVELS := [1, 5, 7]
const SECONDS := 240.0
## One snapshot every STRIDE steps of CD.DT (0.5 s); a window is WINDOW snapshots (1 s).
const STRIDE := 5
const WINDOW := 2
const SLACK := 1.05
## A blow's recoil moves the figure it struck (Person.hurt knocks him 1.2 back): only a figure struck in the window gets this slack (the CW2 figures this audit fails ran 2 to 4 u/s over).
const PUSH := 0.6
## A little for the crowd's push-apart on a figure nobody struck.
const NUDGE := 0.1
## How far behind his slot a straggler may be taken to be when the audit allows him WarPace's catch-up (the code's own most is CLOSE_MAX, 2).
const STRAGGLE := 1.5
## A routed squad's figures run at most this times the march speed (WarPace.ROUT_MULT).
const ROUT := 1.3


static func run(t) -> void:
	for level in LEVELS:
		for look in [Town.Look.DAY, Town.Look.NIGHT]:
			_battle(t, level, look)
	# the canary: CW2's charge back in WarPace must trip the audit
	WarPace.cw2_charge = true
	var over := _battle(t, 5, Town.Look.DAY, true)
	WarPace.cw2_charge = false
	t.check(over > 0, "the audit fails when CW2's charge speed is put back (%d windows over)" % over)


## The most a figure of `sq` may cover in a window whose lead went `lead_speed`.
static func _allowed(sq: WarSquad, p: Person, lead_speed: float) -> float:
	var pace := sq.slowest_pace()
	var march := DummyEnemy.WALK_SPEED * pace * WarSquad.MARCH_STEP
	if sq.broken():
		return ROUT * march * SLACK + 0.05
	if sq.current_order == WarSquad.Order.CREW or sq.current_order == WarSquad.Order.GUARD:
		var at := maxf(lead_speed, march)  # (the lead of a guard or a crew is the engine or the guarded thing: its own speed)
		return maxf(maxf(1.25 * at, DummyEnemy.WALK_SPEED * p.pace), _closing(at, march, WarPace.CLOSE_MAX)) * SLACK + 0.05
	if sq.mounted() or sq.unit() == WarUnits.H9:
		var gallop := DummyEnemy.WALK_SPEED * pace * 1.6
		return 1.6 * maxf(minf(lead_speed, gallop), gallop) * SLACK
	var ref := maxf(minf(lead_speed, march * WarPace.CHARGE_MULT), march)  # (a foot lead goes at most CHARGE_MULT x march: a lead that sprints cannot carry its block)
	return maxf(1.2 * ref, _closing(ref, march, STRAGGLE)) * SLACK  # (a figure behind his slot closes at up to the dress cap, WarPace.CLOSE_GAIN per unit behind)


## What WarPace.dress_cap allows a figure `behind` units behind his slot, written out here so the canary's switch (which makes dress_cap infinite) cannot loosen the audit.
static func _closing(lead_now: float, march: float, behind: float) -> float:
	if lead_now < WarPace.STANDING:
		return maxf(WarPace.DRESS_MIN, WarPace.DRESS_CAP * maxf(lead_now, march))
	return maxf(WarPace.DRESS_MIN, (WarPace.DRESS_CAP + WarPace.CLOSE_GAIN * clampf(behind, 0.0, WarPace.CLOSE_MAX)) * lead_now)


## Returns the number of windows over the cap; reports through `t` unless `quiet`.
static func _battle(t, level: int, look: int, quiet := false) -> int:
	var m := CrusadeMuster.make("aldermere", 198, 0, level)
	var s := CD._world(1, [], m, look)
	var d: CrusadeDirector = s.d
	var snaps: Array[Dictionary] = []
	var leads: Array[Dictionary] = []
	var last := {}
	var lead_at := {}
	var lead_path := {}  # squad -> the ground its lead has covered so far (a guarded thing that dances in a fight covers more than its net move)
	var jumped := {}
	var struck := {}  # figure id -> the last step he lost health (a blow knocks its victim back 1.2, which is no pace)
	var warps := {}  # figure id -> Person.warps last step
	var hp := {}
	var prev_ls := {}  # each squad's lead speed over the window before (a guard's cap follows a smoothed measure, which trails the thing's stops by a moment)
	var step := [0]
	var worst := [0.0, ""]
	var bad := [0]
	var windows := [0]
	CD._run(s, SECONDS, func() -> void:
		step[0] += 1
		var all: Array[WarSquad] = []
		all.append_array(d.halcyon)
		all.append_array(d.ours)
		for sq in all:
			if lead_at.has(sq):
				lead_path[sq] = float(lead_path.get(sq, 0.0)) + (lead_at[sq] as Vector2).distance_to(sq.lead())
			lead_at[sq] = sq.lead()
			for p in sq.members():
				var id := p.get_instance_id()
				if warps.has(id) and p.warps != int(warps[id]):
					jumped[id] = step[0]  # (the code set him down: a block forming, a slot lock, a ring-apart, a wrap)
				warps[id] = p.warps
				if hp.has(id) and p.health < float(hp[id]):
					struck[id] = step[0]
				hp[id] = p.health
		if step[0] % STRIDE != 0:
			return
		var snap := {}
		var lead := {}
		for sq in all:
			lead[sq] = float(lead_path.get(sq, 0.0))
			for p in sq.members():
				snap[p.get_instance_id()] = p.ground_pos
		snaps.append(snap)
		leads.append(lead)
		if snaps.size() <= WINDOW:
			return
		var then: Dictionary = snaps[snaps.size() - 1 - WINDOW]
		var then_lead: Dictionary = leads[leads.size() - 1 - WINDOW]
		var start: int = step[0] - WINDOW * STRIDE
		var secs := float(WINDOW * STRIDE) * CD.DT
		for sq in all:
			var ls := 0.0
			if then_lead.has(sq):
				ls = (float(lead_path.get(sq, 0.0)) - float(then_lead[sq])) / secs
			var now_ls := ls
			ls = maxf(ls, float(prev_ls.get(sq, 0.0)))
			prev_ls[sq] = now_ls
			for p in sq.members():
				var id := p.get_instance_id()
				if not then.has(id) or int(jumped.get(id, -99)) >= start:
					continue
				var v := (then[id] as Vector2).distance_to(p.ground_pos) / secs
				var cap := _allowed(sq, p, ls) + (PUSH if int(struck.get(id, -99)) >= start else NUDGE)
				windows[0] += 1
				if v > cap:
					bad[0] += 1
					if v - cap > float(worst[0]):
						worst[0] = v - cap
						worst[1] = "%s %s at %.1f s: %.2f u/s over a cap of %.2f (mind %d, order %d, cap %.2f, broken %s)" % ["ours" if sq.side == WarSquad.SIDE_OURS else "Halcyon", sq.unit(), d.elapsed, v, cap, p.mind, sq.current_order, p.speed_cap, sq.broken()]
		if snaps.size() > WINDOW + 2:
			snaps.pop_front()
			leads.pop_front())
	if not quiet:
		t.check(windows[0] > 500, "level %d look %d: the audit sampled %d figure windows" % [level, look, windows[0]])
		t.check(bad[0] == 0, "level %d look %d: no figure outran his block (%d of %d windows over; worst %s)" % [level, look, bad[0], windows[0], worst[1]])
	CD._done(s)
	return bad[0]

