extends RefCounted
## The speed audit (Crusade War 3 Task 1, spec 3.1 and 12): over a whole headless battle nobody on the War Field outruns his block. Every living foot figure of a squad goes
## at most 1.2 x his lead's speed over any one-second window (a routed squad: ROUT_MULT x the march speed, plus 5%); riders at most GALLOP_MULT x their gallop; crews and
## guards at most CREW_CAP x their lead's speed; a window with a jump in it (a block forming sets its figures on their slots) is skipped. Levels 1, 5 and 7, DAY and NIGHT.
## Nothing here casts a power, so no panic is exempt.

const CD := preload("res://tests/test_crusade_director.gd")
const LEVELS := [1, 5, 7]
const SECONDS := 240.0
## One snapshot every STRIDE steps of CD.DT (0.5 s); a window is WINDOW snapshots (1 s).
const STRIDE := 5
const WINDOW := 2
const SLACK := 1.05
## A blow's recoil and the crowd's push-apart move a figure a little without his pace (the CW2 figures this audit fails ran 2 to 4 u/s over).
const PUSH := 0.45
## One step moving this far is a jump, not a walk (3 u/s at 0.1 s a step; the fastest walk is a gallop of about 2): a block re-forming sets its figures on their new slots in one step.
const JUMP := 0.3
## A routed squad's figures run at most this times the march speed (WarPace.ROUT_MULT).
const ROUT := 1.3


static func run(t) -> void:
	for level in LEVELS:
		for look in [Town.Look.DAY, Town.Look.NIGHT]:
			_battle(t, level, look)


## The most a figure of `sq` may cover in a window whose lead went `lead_speed`.
static func _allowed(sq: WarSquad, p: Person, lead_speed: float) -> float:
	var pace := sq.slowest_pace()
	var march := DummyEnemy.WALK_SPEED * pace * WarSquad.MARCH_STEP
	var ref := maxf(lead_speed, march)
	if sq.broken():
		return ROUT * march * SLACK + 0.05
	if sq.mounted() or sq.unit() == WarUnits.H9:
		var gallop := DummyEnemy.WALK_SPEED * pace * 1.6
		return 1.6 * maxf(lead_speed, gallop) * SLACK
	if sq.current_order == WarSquad.Order.CREW or sq.current_order == WarSquad.Order.GUARD:
		return maxf(1.25 * ref, DummyEnemy.WALK_SPEED * p.pace) * SLACK + 0.05
	return 1.2 * ref * SLACK


static func _battle(t, level: int, look: int) -> void:
	var m := CrusadeMuster.make("aldermere", 198, 0, level)
	var s := CD._world(1, [], m, look)
	var d: CrusadeDirector = s.d
	var snaps: Array[Dictionary] = []
	var leads: Array[Dictionary] = []
	var last := {}
	var lead_at := {}
	var lead_path := {}  # squad -> the ground its lead has covered so far (a guarded thing that dances in a fight covers more than its net move)
	var jumped := {}
	var blown := {}
	var hp := {}  # each figure's health last step: a blow knocks its victim back 1.2 (Person.hurt), which is no pace, so a window with a blow in it is skipped like a jump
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
				if last.has(id) and (last[id] as Vector2).distance_to(p.ground_pos) > JUMP:
					jumped[id] = step[0]
					jumped[sq] = step[0]  # (the neighbours a jumped figure lands among are pushed apart for a moment: no pace either)
				last[id] = p.ground_pos
				if hp.has(id) and p.health < float(hp[id]):
					jumped[id] = step[0]
					blown[sq] = step[0]  # (a blow in the squad also shoves the ones beside the victim)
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
				if not then.has(id) or int(jumped.get(id, -99)) >= start or int(jumped.get(sq, -99)) >= start or int(blown.get(sq, -99)) >= start - 4:
					continue
				var v := (then[id] as Vector2).distance_to(p.ground_pos) / secs
				var cap := _allowed(sq, p, ls) + PUSH
				windows[0] += 1
				if v > cap:
					bad[0] += 1
					if v - cap > float(worst[0]):
						worst[0] = v - cap
						worst[1] = "%s %s at %.1f s: %.2f u/s over a cap of %.2f (mind %d, order %d, cap %.2f, broken %s)" % ["ours" if sq.side == WarSquad.SIDE_OURS else "Halcyon", sq.unit(), d.elapsed, v, cap, p.mind, sq.current_order, p.speed_cap, sq.broken()]
		if snaps.size() > WINDOW + 2:
			snaps.pop_front()
			leads.pop_front())
	t.check(windows[0] > 500, "level %d look %d: the audit sampled %d figure windows" % [level, look, windows[0]])
	t.check(bad[0] == 0, "level %d look %d: no figure outran his block (%d of %d windows over; worst %s)" % [level, look, bad[0], windows[0], worst[1]])
	CD._done(s)

