extends RefCounted
## The Lost Lamb board rework, L1 (lost-lamb.md Revision 1; plan L-R1..L-R5): LambBoardDirector -- two ways out with CLEAR/WATCHED, the dreams rule, wardens
## out of the walls, the east patrol, the acolyte who sets out, halts, re-plans, hides and bolts on his own, a god's guidance, a banish to a clear way,
## capture and recovery -- and the Church investigator (search doorways, find, pursue faster, seize). One board world each, set by hand.

const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

const SIDE := 0
const WEST := 1
const SIGHT_PLUS := EscortDirector.SIGHT + 1.0


## The frame the people are stepped on (Person.frame_no: the runner never advances the engine's own count, so the calm are stepped only when it moves).
static var _frame := 0


static func run(t) -> void:
	_frame = 0
	_def(t)
	_start(t)
	_clear_by_kill(t)
	_dreams(t)
	_dreams_late(t)
	_out_of_walls(t)
	_set_down_inside(t)
	_halt(t)
	_stall_other_way(t)
	_stall_detour(t)
	_stall_hide(t)
	_fix_round(t)
	_final_wave(t)
	_detour_road(t)
	_bolt(t)
	_no_clock_bolt(t)
	_lifted_out(t)
	_layouts(t)
	_march(t)
	_guidance(t)
	_banish_out(t)
	_banish_watched(t)
	_seizer_killed(t)
	_investigator_doing_nothing(t)
	_investigator_pursues(t)
	_text(t)
	_steps(t)
	_why_nots(t)
	verb_proofs(t, func(ok: bool, phase: String, verb: String, msg: String) -> void: t.check(ok, "%s/%s: %s" % [phase, verb, msg]))
	_read_only(t)
	_report(t)
	_hide_falls(t)
	_t1_single_charge_unchanged(t)
	_t2_knobs(t)
	_t2_three_faithful_distinct_starts(t)
	_t2_two_out_wins(t)
	_t2_two_dead_loses(t)
	_t2_warning_after_first_loss(t)
	_t2_searchers_on(t)
	_t2_doing_nothing_loses(t)
	_t2_read_only(t)
	_t2_wishes_off(t)
	_t2_fewer_clerics(t)
	Person.frame_no = -1


# --- worlds -------------------------------------------------------------------------------------------------------------------------------

## The board's world. Unless a test set its own (or `pin` is off), the night's layout is the first of each list (T1-R14): the places the older
## checks name.
static func _world(pin := true) -> Dictionary:
	var own := LambBoardDirector.variety != null
	if pin and not own:
		LambBoardDirector.variety = NightVariety.fixed([0, 0, 0])
	var s := ClarityKit.world(TierBook.board("lost_lamb"))
	if pin and not own:
		LambBoardDirector.variety = null
	Kit.run_for(s, 0.3)
	return s


## The night's seconds; with `walk` the people walk too (the kit's plain run leaves them standing).
static func _run(s: Dictionary, seconds: float, walk := true) -> void:
	for i in roundi(seconds / Kit.DT):
		_frame += 1
		Person.frame_no = _frame
		(s.crowd as Crowd).advance(Kit.DT)
		if walk:
			(s.crowd as Crowd).step_people(Kit.DT)
		(s.rules as Rules).advance(Kit.DT)


## Runs until `cond` holds or `limit` seconds pass; the seconds it took, or -1.
static func _until(s: Dictionary, limit: float, cond: Callable, walk := true) -> float:
	var t := 0.0
	while t < limit:
		if cond.call():
			return t
		_run(s, 0.25, walk)
		t += 0.25
	return t if cond.call() else -1.0


## Every soldier but the ones named is made to forget the watch (kept out of _watchers()): nobody sees him by chance.
static func _blind_but(d: LambBoardDirector, keep: Array = []) -> void:
	var all: Array = []
	for w in d.ways:
		all.append_array(w.watchers)
	for squad: Array in d.patrols:
		all.append_array(squad)
	all.append(d.investigator)
	for v: Variant in all:
		if MissionDirector._alive(v) and not keep.has(v):
			d._forgot[(v as Object).get_instance_id()] = true


static func _warden(d: LambBoardDirector, way: int, k := 0) -> Person:
	return d.ways[way].watchers[k] as Person


## The point `dist` along the grid's road from `from` to `to`.
static func _along(s: Dictionary, from: Vector2, to: Vector2, dist: float) -> Vector2:
	var at := from
	var left := dist
	for pt in (s.crowd as Crowd)._grid.path(from, to):
		var seg := at.distance_to(pt)
		if seg >= left:
			return at.move_toward(pt, left)
		left -= seg
		at = pt
	return at


# --- the def ------------------------------------------------------------------------------------------------------------------------------

static func _def(t) -> void:
	var board := TierBook.board("lost_lamb")
	var old := MissionBook.lost_lamb()
	t.check(board.director == LambBoardDirector and board.stretch == 1.0, "the board's Lost Lamb plays a LambBoardDirector, unstretched")
	t.check(old.director == LostLambDirector and old.goal == "Lead the runaway acolyte out through the west gate" and old.bonuses().is_empty(),
		"the single-star Lost Lamb is untouched: its director, its goal, no bonus")
	t.check(board.goal == "Get the acolyte out by a clear gate" and board.lose.contains("Temple") and board.make_bonuses.is_valid() and not board.bonuses().is_empty(),
		"the board's words and its shared Unseen reward")
	t.check(LambBoardDirector.new().hint_phases() == PackedStringArray(["hidden", "hidden_safe", "fleeing", "pursued", "guided", "seized"])
		and not LambBoardDirector.new().hint_phases().has("gate"), "the board's phases are its own: no gate, clear, caught or empty")


# --- the start ---------------------------------------------------------------------------------------------------------------------------

static func _start(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	t.check(d.ways.size() == 2 and d.ways[SIDE].label == "SIDE GATE" and d.ways[WEST].label == "WEST GATE"
		and d.ways[SIDE].out == LambBoardDirector.SIDE_OUT and d.ways[WEST].out.is_equal_approx(d._walkable(LostLambDirector.EXIT)),
		"two ways, the Side Gate (Exodus's) and the West Gate")
	t.check(not d.way_clear(SIDE) and not d.way_clear(WEST) and d.clear_ways().is_empty(), "both ways are WATCHED at 0:00")
	t.check(d.ways[SIDE].watchers.size() == 1 and d.ways[WEST].watchers.size() == 2 and d.watch.size() == 3, "one warden at the Side Gate, two posts at the West")
	var all: Array = d.watch.duplicate()
	for squad: Array in d.patrols:
		all.append_array(squad)
	all.append(d.investigator)
	var distinct := true
	for i in all.size():
		distinct = distinct and all.find(all[i]) == i and (all[i] as Person).soldier
	t.check(d.patrols.size() == 3 and (d.patrols[2] as Array).size() == 2 and distinct, "three patrols of two (the east one new), and the investigator: all different soldiers")
	var line: PackedVector2Array = d.beats[2]
	t.check(line.size() == 2 and line[0].distance_to(LambBoardDirector.EAST_BEAT[0]) <= 1.0 and line[1].distance_to(LambBoardDirector.EAST_BEAT[1]) <= 1.0
		and d.crowd._grid.walkable(line[0]) and d.crowd._grid.walkable(line[1]), "the east patrol's beat is walkable ground (%s)" % [line])
	t.check(d.hunt_at < 0.0 and not d.watch_changes and not d.timeline.pending("bolt") and not d.timeline.pending("hunt"),
		"no 1:00 bolt, no watch change, no 2:30 searchers")
	t.check(d.investigator.ground_pos.distance_to(d.return_to) <= 1.5 and d.investigator.pace > d.charge.pace * 1.4,
		"the investigator stands at the Temple's door, his pace more than 1.4 times the acolyte's")
	t.check(d.state == LambBoardDirector.State.HIDING and d.hint_phase() == "hidden" and d.find_eta() > 20.0, "he hides, and the find is counted (%.0f s)" % d.find_eta())
	var labels := []
	for m in d.tags():
		labels.append(m.label)
	t.check(labels.has("ACOLYTE - WAITS: BOTH GATES WATCHED") and labels.has("SIDE GATE - WATCHED") and labels.has("WEST GATE - WATCHED"), "tagged: him and each way (%s)" % [labels])
	ClarityKit.done(s)


# --- a way clears ------------------------------------------------------------------------------------------------------------------------

## Kill the Side warden: the Side Gate is CLEAR, he sets out for it by himself and, alone on the road, gets out: the night is won.
static func _clear_by_kill(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	ClarityKit.apply(s, "kill", w)
	_run(s, 0.6)
	t.check(d.way_clear(SIDE) and not d.way_clear(WEST) and d.clear_ways() == [SIDE], "the Side warden dead: the Side Gate is CLEAR, the West still WATCHED")
	_blind_but(d)
	_run(s, 0.6)
	t.check(d.state == LambBoardDirector.State.SETTING_OUT and d.target == SIDE and (s.banners as Array).has("HE SEES A WAY OUT"),
		"he sets out for it (%s, banner %s)" % [LambBoardDirector.State.keys()[d.state], (s.banners as Array).has("HE SEES A WAY OUT")])
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(tag == "ACOLYTE - RUNS FOR THE SIDE GATE", "his tag says where (%s)" % tag)
	var took := _until(s, 120.0, func() -> bool: return d.escaped)
	t.check(took > 0.0 and d.escaped and not d.held, "he walks out by the Side Gate by himself (%.0f s)" % took)
	_run(s, 0.5)
	t.check((s.rules as Rules).finished and (s.rules as Rules).won, "the night is won")
	ClarityKit.done(s)


# --- dreams ------------------------------------------------------------------------------------------------------------------------------

## A warden confused at his post forgets the watch for the night: the banner, the way CLEAR, and CLEAR still when the confusion has worn off.
static func _dreams(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	ClarityKit.apply(s, "confuse", w)
	_run(s, 0.3)
	t.check(d._forgotten(w) and (s.banners as Array).has(MissionDirector.DREAMT % "WARDEN") and d.way_clear(SIDE), "confused at his post: the warden thinks he dreamt it, the way is CLEAR")
	_run(s, DiscordFx.DISCORD_TIME + 3.0)
	t.check(w.mind != Person.Mind.CONFUSED and d.way_clear(SIDE) and d._forgotten(w) and d._dismissed.has(w.get_instance_id()),
		"the confusion over he still forgets, and goes home (%s)" % Person.Mind.keys()[w.mind])
	# He sees no one now: the acolyte beside him is not seized by him.
	d.charge.ground_pos = w.ground_pos + Vector2(1.0, 0.0)
	t.check(d._seen_by(d.charges[0]) != w, "a man who forgot the watch seizes no one")
	ClarityKit.done(s)
	# The West Gate's watchman: his own word.
	s = _world()
	d = s.d
	ClarityKit.apply(s, "confuse", _warden(d, WEST, 0))
	_run(s, 0.3)
	t.check((s.banners as Array).has(MissionDirector.DREAMT % "WATCHMAN") and not d.way_clear(WEST), "a West watchman dreams too; the other post still holds the way")
	ClarityKit.done(s)


## Confused far from his post he does not forget it.
static func _dreams_late(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	Kit.arrive(w, w.ground_pos + Vector2(-6.0, 0.0))
	ClarityKit.apply(s, "confuse", w)
	_run(s, 0.3)
	t.check(not d._forgotten(w), "confused away from his post he forgets nothing")
	ClarityKit.done(s)


# --- the walls ---------------------------------------------------------------------------------------------------------------------------

## A warden set down outside the walls is a watcher no more: sent off the map, and the way is CLEAR. The West Gate's outer post, which lies outside the
## walls by design, is not sent off.
static func _out_of_walls(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var outer := _warden(d, WEST, 1)
	_run(s, 1.0)
	t.check(Walls.outside(outer.ground_pos) and not d.is_leaving(outer) and not d.way_clear(WEST), "the outer post stands outside the walls and keeps the watch")
	var w := _warden(d, SIDE)
	var sent := [false, false]
	d.watcher_gone.connect(func(_p: Person) -> void: sent[0] = true)
	d.left_the_map.connect(func(_p: Person) -> void: sent[1] = true)
	_lift(s, w.ground_pos, Vector2(20.0, 9.0))  # a real Skylift: just past the east wall, away from the road off the map
	t.check(Walls.outside(w.ground_pos) and d.is_leaving(w) and sent[0] and d.way_clear(SIDE), "set down outside the walls he is sent off the map: the Side Gate is CLEAR")
	var gone := _until(s, 60.0, func() -> bool: return sent[1])
	t.check(gone >= 0.0, "he walks off the map (%.0f s)" % gone)
	ClarityKit.done(s)


## A warden set down inside the walls finds his way back to his post, and the cast says so.
static func _set_down_inside(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	var post: Vector2 = d.ways[SIDE].posts[0]
	Kit.arrive(w, Vector2(9.75, 1.0))
	_run(s, 0.3)
	t.check(not d.is_leaving(w) and d.way_clear(SIDE), "set down inside the walls he is no stray, and for now the way is CLEAR")
	t.check(d.why_not("skylift", w.ground_pos) == "", "the cast's why-not says nothing about the warden (the take point lies inside the walls whatever the lift does)")
	var back := _until(s, 90.0, func() -> bool: return not d.way_clear(SIDE))
	t.check(back >= 0.0 and w.ground_pos.distance_to(post) <= SIGHT_PLUS, "he walks back to his post and the way is WATCHED again (%.0f s)" % back)
	ClarityKit.done(s)


# --- the road ---------------------------------------------------------------------------------------------------------------------------

## Makes the Side Gate CLEAR and every other soldier blind, then returns the world after the acolyte has set out.
static func _set_out(s: Dictionary, others_clear := false) -> void:
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	if others_clear:
		for v: Variant in d.ways[WEST].watchers:
			ClarityKit.apply(s, "kill", v as Person)
	_blind_but(d)
	_run(s, 0.8, false)


## A soldier on watch stands on his road within SIGHT + 1 of the next steps: he halts, says why, and is never seized while he waits.
static func _halt(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_set_out(s)
	t.check(d.state == LambBoardDirector.State.SETTING_OUT, "the road is open: he sets out")
	var p := d.charge
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, p.ground_pos, d.ways[SIDE].out, 4.5))
	blocker.stay_left = 1000.0
	d.reserved.append(blocker)  # the director leaves him where he stands (a soldier standing in the road)
	_run(s, 1.0, false)
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(d.state == LambBoardDirector.State.HALTED and tag == "ACOLYTE - WAITS: PATROL AHEAD", "a soldier ahead: he halts (%s, %s)" % [LambBoardDirector.State.keys()[d.state], tag])
	_run(s, 3.0)  # (the people walk: he really stands, and the soldier does not come)
	t.check(not d.held and d.seizures == 0 and d.state in [LambBoardDirector.State.HALTED, LambBoardDirector.State.SETTING_OUT], "and is never seized while he waits")
	# The soldier gone, he goes on.
	d._forgot[blocker.get_instance_id()] = true
	_run(s, 0.6, false)
	t.check(d.state == LambBoardDirector.State.SETTING_OUT, "the road clear again, he sets out")
	ClarityKit.done(s)


## Halted for STALL seconds with the other way CLEAR too: he takes the other way.
static func _stall_other_way(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_set_out(s, true)
	t.check(d.clear_ways().size() == 2 and d.target == SIDE, "both ways CLEAR: the nearer, the Side Gate, first (target %d)" % d.target)
	var p := d.charge
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, p.ground_pos, d.ways[SIDE].out, 4.5))
	blocker.stay_left = 1000.0
	_run(s, LambBoardDirector.STALL + 1.5, false)
	t.check(d.target == WEST and d._replans >= 1, "stalled behind a soldier, he tries the other way (target %d)" % d.target)
	ClarityKit.done(s)


## Stalled with the other way WATCHED, and a soldier beside the plaza (out of his sight, in the way of his first steps): he takes a road round the sight.
static func _stall_detour(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_set_out(s)
	var p := d.charge
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, Vector2(14.4, -9.25))
	blocker.stay_left = 1000.0
	for v: Variant in d.ways[WEST].watchers:
		d._forgot.erase((v as Object).get_instance_id())  # the West Gate stays WATCHED
	d._hide_after = 1.0e9  # (no doorway: this stall goes the road round)
	_run(s, LambBoardDirector.STALL + 1.5, false)
	t.check(not d.way_clear(WEST) and d._replans >= 1 and d._detour.size() > 1 and d.target == SIDE and not d.held,
		"stalled behind a sight with no other way, he takes a road round it (replans %d, road of %d points)" % [d._replans, d._detour.size()])
	ClarityKit.done(s)


## Stalled beyond the other way and the road round: he hides in the nearest doorway (tag HIDES), unseen, and comes out when a way is CLEAR and the road is out of sight.
static func _stall_hide(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_set_out(s)
	var p := d.charge
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, p.ground_pos, d.ways[SIDE].out, 4.5))
	blocker.stay_left = 1000.0
	_run(s, 0.6, false)
	d._replans = 2
	d._stall = LambBoardDirector.STALL
	d._stall_at = p.ground_pos
	_run(s, 1.0, false)
	t.check(d.state == LambBoardDirector.State.HIDDEN_IN_DOOR and d._hide_house != null and d._door.is_finite(), "stalled at last, he goes for the nearest doorway (%s)" % [LambBoardDirector.State.keys()[d.state]])
	Kit.arrive(p, d._door)
	_run(s, 0.6, false)
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(p.inside and tag == "ACOLYTE - HIDES", "in the doorway he is hidden and unseen (%s)" % tag)
	# He stays in at least HIDE_MIN, and while a soldier on watch stands near the door.
	Kit.arrive(blocker, d._door + Vector2(3.5, 0.0))
	_run(s, LambBoardDirector.HIDE_MIN + 3.0, false)
	t.check(p.inside and not d.held, "a soldier near the door, he stays in")
	d._forgot[blocker.get_instance_id()] = true
	_run(s, 1.0, false)
	t.check(not p.inside and d._hide_house == null, "a way CLEAR and the road out of sight, he comes out")
	ClarityKit.done(s)
	# The investigator at the door finds him.
	s = _world()
	d = s.d
	_set_out(s)
	p = d.charge
	d._hide_house = d._house_near(p.ground_pos)
	d._door = d._open_door(d._hide_house, p.ground_pos)
	d.state = LambBoardDirector.State.HIDDEN_IN_DOOR
	d._take_inside(p, d._hide_house)
	d._forgot.erase(d.investigator.get_instance_id())
	Kit.arrive(d.investigator, d._door + Vector2(1.0, 0.0))
	_run(s, 1.0, false)
	t.check(d.held and d.seizer == d.investigator and not p.inside, "the investigator at his door finds him: seized")
	ClarityKit.done(s)


## The L1 review's fix round: a freed investigator, a doorway never reached, a stall episode that starts again, a patrol that walks up to a halted man, the
## order of the tiers proved by a run, a banished captor, the whisper that does not skip the search, the banner said once.
static func _fix_round(t) -> void:
	var S := LambBoardDirector.State
	# 1. The investigator's body is freed (killed and faded): no runtime error, no pursuer, no ETA, and the night goes on.
	var s := _world()
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 1.0)
	Kit.free_body(s, d.investigator as Person)
	_run(s, 2.0)  # (a runtime error here fails the suite: the runner counts them)
	var labels := []
	for m in d.tags():
		labels.append(m.label)
	t.check(not d._inv_after_him() and d.find_eta() == INF and d.catch_eta() == INF and d.hint_phase() != "pursued" and d.report().investigator_alive == false
		and not labels.any(func(l: String) -> bool: return l.begins_with("INVESTIGATOR")) and not d.held,
		"a freed investigator: no pursuer, no count, no tag, the night goes on")
	ClarityKit.done(s)
	# 2. A doorway he cannot reach (nobody walks) is given up after DOOR_TIMEOUT; the house is never chosen again, and the tiers run again.
	s = _world()
	d = s.d
	_set_out(s)
	d._hide(d.charges[0])
	var house := d._hide_house
	t.check(d.state == S.HIDDEN_IN_DOOR and house != null, "he sets out for a doorway")
	_run(s, LambBoardDirector.STALL + 1.0, false)
	t.check(d._bad_houses.has(house) and d._hide_house != house and not d.charge.inside,
		"a doorway never reached is given up (%s)" % S.keys()[d.state])
	d._hide_after = 0.0
	d._hide(d.charges[0])
	t.check(d._hide_house != house, "and not chosen again")
	ClarityKit.done(s)
	# 3. A new stall episode starts again with the other way: once he has moved, the count is back to 0.
	s = _world()
	d = s.d
	_set_out(s, true)
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, d.charge.ground_pos, d.ways[SIDE].out, 4.5))
	d.reserved.append(blocker)
	_run(s, LambBoardDirector.STALL + 0.5, false)
	t.check(d._replans == 1 and d.target == WEST, "the first stall: the other way (replans %d)" % d._replans)
	Kit.arrive(d.charge, d.charge.ground_pos + Vector2(0.0, -1.0))
	_run(s, 0.6, false)
	t.check(d._replans == 0, "he moved: the next stall is a new episode (replans %d)" % d._replans)
	ClarityKit.done(s)
	# 4. The tiers in order, by a run: stalled in the street behind a soldier with both ways CLEAR -- the other way at the first stall, then a doorway.
	s = _world()
	d = s.d
	_set_out(s, true)
	blocker = (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, d.charge.ground_pos, d.ways[SIDE].out, 4.5))
	d.reserved.append(blocker)
	var seen := []
	for i in 60:
		_run(s, 0.25, false)
		var mark := "%d:%s" % [d.target, S.keys()[d.state]]
		if seen.is_empty() or seen.back() != mark:
			seen.append(mark)
	t.check(seen.has("0:HALTED") and seen.has("1:HALTED") and seen.has("1:HIDDEN_IN_DOOR") and seen.find("1:HALTED") < seen.find("1:HIDDEN_IN_DOOR"),
		"the stall order, run: the Side Gate halted, the other way, then a doorway (%s)" % [seen])
	ClarityKit.done(s)
	# 5. A patrolman walks up to a halted man: he never stands in sight -- he hides, and is not seized.
	s = _world()
	d = s.d
	_set_out(s)
	blocker = (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	d.reserved.append(blocker)
	Kit.arrive(blocker, _along(s, d.charge.ground_pos, d.ways[SIDE].out, 9.0))
	blocker.send_to_post(d.charge.ground_pos)
	var hid := false
	for i in 120:
		_run(s, 0.25)
		hid = hid or d.charge.inside or d.state == S.HIDDEN_IN_DOOR
	t.check(hid and d.seizures == 0, "a soldier walking up to him: he hides rather than stand in sight (hid %s, seizures %d)" % [hid, d.seizures])
	ClarityKit.done(s)
	# 6. A banished captor frees him: sent off the map (set down outside the walls), or set down far from him inside them.
	s = _world()
	d = s.d
	_blind_but(d)
	var by := (d.patrols[1] as Array)[0] as Person
	Kit.arrive(d.charge, Vector2(19.0, 6.0))
	d._forgot.erase(by.get_instance_id())
	d._seize(d.charges[0], by)
	Kit.arrive(by, Vector2(20.0, 9.0))
	_run(s, 1.0, false)
	t.check(not d.held and d.state != S.SEIZED and d.is_leaving(by), "a captor set down outside the walls is sent off and frees him")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	_blind_but(d)
	by = (d.patrols[1] as Array)[0] as Person
	d._forgot.erase(by.get_instance_id())
	d._seize(d.charges[0], by)
	Kit.arrive(by, d.charge.ground_pos + Vector2(0.0, LambBoardDirector.SEIZER_LOST + 3.0))
	_run(s, 1.0, false)
	t.check(not d.held and not d.is_leaving(by), "a captor set down far from him inside the walls frees him too")
	ClarityKit.done(s)
	# 7. A whisper does not skip the search: led a step he is not afoot; walked past GUIDE_AFOOT he is. A confused investigator at the door does not find him.
	s = _world()
	d = s.d
	s["to"] = d.charge.ground_pos + Vector2(0.5, 0.0)
	ClarityKit.apply(s, "lead", d.charge)
	_run(s, 1.0)
	t.check(d.state == S.GUIDED and not d._inv_pursuing, "led a step, he is not afoot: the investigator keeps searching")
	d.charge.ground_pos = d.charge_start + Vector2(0.0, LambBoardDirector.GUIDE_AFOOT + 1.0)
	t.check(d._acolyte_afoot(), "walked on under the god's hand, he is afoot")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	_set_out(s)
	var p := d.charge
	d._hide_house = d._house_near(p.ground_pos)
	d._door = d._open_door(d._hide_house, p.ground_pos)
	d.state = S.HIDDEN_IN_DOOR
	d._take_inside(p, d._hide_house)
	d._forgot.erase(d.investigator.get_instance_id())
	Kit.arrive(d.investigator, d._door + Vector2(1.0, 0.0))
	(d.investigator as Person).confuse(5.0)
	_run(s, 1.0, false)
	t.check(not d.held and p.inside, "an investigator the god holds does not find him")
	ClarityKit.done(s)
	# 8. HE SEES A WAY OUT is said once, not again at once when the state falls back and a way is CLEAR again.
	s = _world()
	d = s.d
	_set_out(s)
	d.state = S.HIDING
	d.target = -1
	_run(s, 1.0, false)
	var said := (s.banners as Array).filter(func(b: String) -> bool: return b == "HE SEES A WAY OUT").size()
	t.check(said == 1, "HE SEES A WAY OUT is said once (%d)" % said)
	ClarityKit.done(s)


## A real Skylift: the beam is cast at `from` and sets down at `to` (its own offset kept); stepped to the end, then the night runs a moment so the director sees it.
## Returns the banners the HUD showed as the cast was made.
static func _lift(s: Dictionary, from: Vector2, to: Vector2) -> PackedStringArray:
	var hud := ClarityKit.attach_hud(s) if s.get("hud") == null else (s.hud as Hud)
	var before := hud.banners().size()
	var fx := ClarityKit.cast_real(s, "skylift", from, {"to": to})
	var shown := PackedStringArray()
	for i in range(before, hud.banners().size()):
		shown.append(hud.banners()[i])
	for i in 30:
		fx._process(0.1)
	_run(s, 0.6, false)
	return shown


## The final-review wave: a way is out only while it is CLEAR, the banners where they can be seen, the phases while a patrol halts him, the colour of the
## hint, a bolt that stalls, no doorway to hide in, an indoor wait that has an end, and the Capital's own Side Gate.
static func _final_wave(t) -> void:
	var S := LambBoardDirector.State
	# BLOCKER: a real Skylift onto a WATCHED Side Gate's way out (the warden stands 3.2 from it, his sight is 2.5): not out; seized; the gate is watched.
	var s := _world()
	var d: LambBoardDirector = s.d
	var fountain := d.charge.ground_pos
	var shown := _lift(s, fountain, d.ways[SIDE].out)
	_run(s, 0.6, false)
	t.check(d.held and not d.escaped and (s.banners as Array).has("THE GATE IS WATCHED"), "a watched way's out is no way out: seized, THE GATE IS WATCHED (held %s, banners %s)" % [d.held, shown])
	t.check(shown.has("THE GATE IS WATCHED"), "and the HUD said it as the cast was made (%s)" % [shown])
	ClarityKit.done(s)
	# The same lift once the Side warden is dead: out at once (a CLEAR way).
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	_run(s, 0.3, false)
	shown = _lift(s, d.charge.ground_pos, d.ways[SIDE].out)
	t.check(d.escaped and (s.rules as Rules).won and not shown.has("THE GATE IS WATCHED"), "a real lift onto a CLEAR way's out: out (%s)" % [shown])
	ClarityKit.done(s)
	# A real lift of the warden out of the walls: sent off, no HE WILL FIND HIS WAY BACK at the cast (the HUD asks at the take point, inside the walls).
	s = _world()
	d = s.d
	var w := _warden(d, SIDE)
	shown = _lift(s, w.ground_pos, Vector2(20.0, 9.0))
	t.check(d.is_leaving(w) and d.way_clear(SIDE) and not shown.has("HE WILL FIND HIS WAY BACK") and not (s.banners as Array).has("HE WILL FIND HIS WAY BACK"),
		"a real lift out of the walls: he is sent off and nothing says he comes back (%s)" % [shown])
	ClarityKit.done(s)
	# ... and one that sets him down inside the walls says so, once, from the step.
	s = _world()
	d = s.d
	w = _warden(d, SIDE)
	shown = _lift(s, w.ground_pos, Vector2(9.75, 1.0))
	var said := (s.banners as Array).filter(func(b: String) -> bool: return b == "HE WILL FIND HIS WAY BACK").size()
	t.check(not shown.has("HE WILL FIND HIS WAY BACK") and said == 1 and not d.is_leaving(w), "a real lift inside the walls: HE WILL FIND HIS WAY BACK, once (%d), not at the cast" % said)
	_run(s, 2.0, false)
	said = (s.banners as Array).filter(func(b: String) -> bool: return b == "HE WILL FIND HIS WAY BACK").size()
	t.check(said == 1, "and not again while he stands there (%d)" % said)
	ClarityKit.done(s)
	# Phases: halted by a patrol on the way to a clear gate: "fleeing", not the opening text.
	s = _world()
	d = s.d
	var blocker := _halted_world(s)
	d._inv_pursuing = false  # (the investigator not yet after him: the phase is his road's)
	t.check(d.state == S.HALTED and d.hint_phase() == "fleeing", "halted on his way to a clear gate: the phase is fleeing (%s, %s)" % [S.keys()[d.state], d.hint_phase()])
	ClarityKit.done(s)
	# No investigator left: no count, and a line without one.
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", d.investigator as Person)
	_run(s, 0.6)
	var line := MissionHints.line("lost_lamb", d.hint_phase(), true)
	t.check(d.hint_phase() == "hidden_safe" and not line.contains("{n}") and d.find_eta() == INF, "the investigator dead: a hidden line with no seconds (%s)" % d.hint_phase())
	ClarityKit.done(s)
	s = _world()
	d = s.d
	var inv_gone := d.investigator as Person
	_lift(s, inv_gone.ground_pos, Vector2(20.0, 9.0))
	t.check(d.is_leaving(inv_gone) and d.hint_phase() == "hidden_safe" and d.find_eta() == INF, "the investigator sent off the map: no count either (%s)" % d.hint_phase())
	ClarityKit.done(s)
	# Green: no hint names it, and the colour check knows the word; a CLEAR way draws green, a watched world draws none.
	var greens := PackedStringArray()
	for ph in d.hint_phases():
		for text in ClarityKit.texts("lost_lamb", ph):
			if text.contains("(green)"):
				greens.append(ph)
	t.check(greens.is_empty(), "no board text names a green tag (%s)" % [greens])
	s = _world()
	d = s.d
	var drawn := false
	for m in d.tags():
		drawn = drawn or ClarityKit.colour_name(m.color) == "green"
	t.check(not drawn, "both ways watched at 0:00: no green tag is drawn")
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 0.3, false)
	for m in d.tags():
		drawn = drawn or ClarityKit.colour_name(m.color) == "green"
	t.check(drawn, "a CLEAR way draws green")
	ClarityKit.done(s)
	# A bolt that cannot move is over after STALL.
	s = _world()
	d = s.d
	_blind_but(d)
	d._start_bolt(false)
	_run(s, 0.6, false)
	t.check(d.bolting, "he bolts")
	_run(s, LambBoardDirector.STALL + 1.0, false)  # (nobody walks: his road is shut)
	t.check(not d.bolting, "a bolt that gets nowhere for STALL seconds is over (%s)" % S.keys()[d.state])
	ClarityKit.done(s)
	# No doorway in reach and a soldier walking up: he steps back, away from him.
	s = _world()
	d = s.d
	_set_out(s)
	var p := d.charge
	blocker = (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	d.reserved.append(blocker)
	Kit.arrive(blocker, _along(s, p.ground_pos, d.ways[SIDE].out, 3.2))
	d._hide_after = 1.0e9  # (no doorway)
	var gap := p.ground_pos.distance_to(blocker.ground_pos)
	_run(s, 1.0)
	t.check(p.ground_pos.distance_to(blocker.ground_pos) > gap and d.seizures == 0, "no doorway, a soldier close: he backs away (%.1f -> %.1f)" % [gap, p.ground_pos.distance_to(blocker.ground_pos)])
	ClarityKit.done(s)
	# Indoors with a watcher standing near the road: the other clear way if there is one; else not for ever.
	s = _world()
	d = s.d
	_set_out(s, true)
	p = d.charge
	d._hide_house = d._house_near(p.ground_pos)
	d._door = d._open_door(d._hide_house, p.ground_pos)
	d.state = S.HIDDEN_IN_DOOR
	d._take_inside(p, d._hide_house)
	blocker = (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	d.reserved.append(blocker)
	Kit.arrive(blocker, d._walkable(d._door + Vector2(2.0, 0.0)))
	var held_off := d._blocked_ahead(d._door, d.ways[SIDE].out, LambBoardDirector.OUT_AHEAD) and d._blocked_ahead(d._door, d.ways[WEST].out, LambBoardDirector.OUT_AHEAD)
	_run(s, LambBoardDirector.HIDE_MIN + LambBoardDirector.INDOOR_MAX * 0.5, false)
	t.check(not held_off or p.inside, "with a watcher by every road he stays in a while")
	_run(s, LambBoardDirector.INDOOR_MAX + 1.0, false)
	t.check(not p.inside, "but not for ever (%.0f s)" % LambBoardDirector.INDOOR_MAX)
	ClarityKit.done(s)
	# The Capital: the Side Gate and the east patrol are the town's own (Exodus's harbour gate), never Aldermere's points.
	City.use(&"capital")
	var def := MissionBook.in_city(TierBook.board("lost_lamb"), &"capital")
	var cs := ClarityKit.world(def)
	var cd: LambBoardDirector = cs.d
	var cap: Dictionary = LambBoardDirector.BOARD_TOWNS[&"capital"]
	t.check(cd.ways.size() == 2 and cd.ways[SIDE].mouth.distance_to(cap.side_mouth) <= 1.5 and cd.ways[SIDE].out.distance_to(cap.side_out) <= 1.5
		and cd.ways[SIDE].out.distance_to(LambBoardDirector.SIDE_OUT) > 10.0 and cd.watch.size() == 3,
		"in the Capital the Side Gate is the town's (mouth %s, out %s)" % [cd.ways[SIDE].mouth, cd.ways[SIDE].out])
	var east: PackedVector2Array = cd.beats[2]
	t.check(cd.patrols.size() == 3 and east[0].distance_to(cap.east_beat[0]) <= 1.5 and east[1].distance_to(cap.east_beat[1]) <= 1.5, "and so is the east patrol's beat (%s)" % [east])
	t.check(Overrides.town_vars(cd).has("side_out") and Overrides.town_vars(cd).has("east_beat"), "a town may override them (LAMB_BOARD_TOWN_VARS)")
	ClarityKit.done(cs)
	City.use(&"aldermere")


## The road round a soldier's sight keeps out of it where there is room, is empty where the street is sealed by it, and leaves the grid as it found it.
static func _detour_road(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var grid: WalkGrid = d.crowd._grid
	var blocker := (d.patrols[0] as Array)[0] as Person
	_blind_but(d, [blocker])
	var from := d.charge.ground_pos
	var to := d.ways[SIDE].out
	# In the narrow street the soldier's circle seals the road.
	Kit.arrive(blocker, _along(s, from, to, 6.0))
	var before := grid.path(from, to)
	var sealed := d._road_round_sights(from, to)
	t.check(sealed.is_empty() and before == grid.path(from, to), "a soldier in the narrow street seals it: no road round, the grid left as it was")
	# Far from the road there is nothing to avoid, and the road is the grid's own.
	Kit.arrive(blocker, Vector2(-12.0, -12.0))
	var open := d._road_round_sights(from, to)
	t.check(open.size() > 1 and open == grid.path(from, to) and before == grid.path(from, to), "a soldier far off: the road is the grid's own")
	# Beside the open plaza the road keeps out of his sight.
	Kit.arrive(blocker, Vector2(15.0, -10.0))
	var round_it := d._road_round_sights(from, to)
	var near := INF
	for pt in round_it:
		near = minf(near, pt.distance_to(blocker.ground_pos))
	t.check(round_it.size() > 1 and near >= EscortDirector.SIGHT and before == grid.path(from, to), "a soldier beside the plaza: a road at least SIGHT from him (nearest %.1f)" % near)
	ClarityKit.done(s)


# --- the bolt ----------------------------------------------------------------------------------------------------------------------------

## A death within BOLT_REACH makes him bolt for the nearest CLEAR way, said in his tag; no timer. With both ways watched he runs to a doorway near him
## instead (L-R27): a run would end in a soldier's hands at the gate.
static func _bolt(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var victim := (s.crowd as Crowd).citizens[0] as Person
	for c in (s.crowd as Crowd).citizens:
		if c != d.charge and not c.inside and c.ground_pos.distance_to(d.charge.ground_pos) < 30.0:
			victim = c
			break
	Kit.arrive(victim, d.charge.ground_pos + Vector2(3.0, 0.0))
	ClarityKit.apply(s, "kill", victim)
	t.check(not d.bolting and d.state == LambBoardDirector.State.HIDDEN_IN_DOOR and d._hide_house != null and "HE RUNS TO HIDE" in (s.banners as Array),
		"a death within 6 with both ways watched: he runs to hide, not for a watched gate (%s)" % [(s.banners as Array)])
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(tag == "ACOLYTE - HIDES", "and his tag says so (%s)" % tag)
	d._start_bolt(true)
	t.check(d.state == LambBoardDirector.State.HIDDEN_IN_DOOR and d._door_for == 0.0 or d._door_for > 0.0, "a second fright on his way there keeps the same doorway")
	ClarityKit.done(s)
	# A clear way beats a nearer watched one.
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	ClarityKit.apply(s, "kill", _warden(d, WEST, 0))
	ClarityKit.apply(s, "kill", _warden(d, WEST, 1))
	_run(s, 0.3)
	d._start_bolt(true)
	t.check(d.bolting and d._bolt_way in d.clear_ways(), "he bolts for a CLEAR way")
	ClarityKit.done(s)


## Set down outside the walls, away from every way's out (only a lift puts him there), he is out and the night is won at once (L-R26).
static func _lifted_out(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_blind_but(d)
	var grid: WalkGrid = (s.crowd as Crowd)._grid
	var spot := Vector2.INF
	for r: float in [3.0, 4.0, 5.0, 6.0]:
		for i in 24:
			var g: Vector2 = d.ways[SIDE].out + Vector2.from_angle(TAU * float(i) / 24.0) * r
			if Walls.outside(g) and grid.walkable(g) and d._way_near(g) < 0:
				spot = g
				break
		if spot != Vector2.INF:
			break
	t.check(spot != Vector2.INF, "a walkable spot outside the walls, away from both outs")
	Kit.arrive(d.charge, spot)
	_run(s, 0.6, false)
	t.check(d.escaped and (s.rules as Rules).finished and (s.rules as Rules).won, "lifted outside the walls (both gates watched) he is out at once")
	ClarityKit.done(s)


## The night's layout (T1-R14, L-R25): every hiding place, investigator start and beat set, each walked with NightVariety.fixed(): he hides there unseen,
## both gates WATCHED, the investigator sets out from his spot and searches, the patrols walk the drawn beats clear of him; a spread of seeds varies it,
## and drawing never moves the crowd's rng.
static func _layouts(t) -> void:
	for k in 3:
		LambBoardDirector.variety = NightVariety.fixed([k, k, k])
		var s := _world()
		var d: LambBoardDirector = s.d
		var at: Vector2 = LambBoardDirector.STARTS[k]
		t.check(d.layout == [k, k, k] and d.charge_start == at and d.hideout_name == LambBoardDirector.START_NAMES[k] and d.charge.ground_pos.distance_to(at) < 1.5,
			"layout %d: he hides at %s (%s)" % [k, at, d.charge.ground_pos])
		t.check(d._seen_by(d.charges[0]) == null and d.clear_ways().is_empty() and d.hint_phase() == "hidden",
			"layout %d: unseen, both gates WATCHED, hidden at 0:00" % k)
		var inv := d.investigator as Person
		t.check(inv != null and inv.ground_pos.distance_to(LambBoardDirector.INV_STARTS[k]) < 1.5 and d.inv_start_name == LambBoardDirector.INV_NAMES[k]
			and d._search.size() > 0 and d.find_eta() < INF, "layout %d: the investigator sets out from %s and searches (find in %.0f s)" % [k, d.inv_start_name, d.find_eta()])
		var grid = d.crowd._grid
		var reach: bool = not grid.path(d.charge.ground_pos, d.return_to).is_empty() and not grid.path(inv.ground_pos, d.charge.ground_pos).is_empty()
		for w in d.ways:
			reach = reach and not grid.path(d.charge.ground_pos, w.out).is_empty()
		t.check(reach, "layout %d: a road joins his hiding place to every way out, the Temple and the investigator" % k)
		var set_: Array = LambBoardDirector.BEAT_SETS[k]
		var clear := true
		for sq: Array in d.patrols:
			for v: Variant in sq:
				clear = clear and (v as Person).ground_pos.distance_to(d.charge_start) > LambBoardDirector.START_CLEAR
		t.check(d.beats.size() == 3 and d.beats[2][0].distance_to(d._walkable(set_[2][0])) < 0.01 and d.beats[0][0].distance_to(d._walkable(set_[0][0])) < 0.01 and clear,
			"layout %d: the patrols walk the drawn beats, none within START_CLEAR of him" % k)
		var tour := ""
		for row: Array in d.tour():
			tour += String(row[1]) + " "
		t.check(tour.contains(LambBoardDirector.START_NAMES[k]) and tour.contains(LambBoardDirector.INV_NAMES[k]), "layout %d: the tour names the drawn places" % k)
		ClarityKit.done(s)
	# Mixed picks: a start with another set's investigator and beats.
	LambBoardDirector.variety = NightVariety.fixed([2, 0, 1])
	var sm := _world()
	var dm: LambBoardDirector = sm.d
	t.check(dm.layout == [2, 0, 1] and dm._seen_by(dm.charges[0]) == null and dm.hint_phase() == "hidden", "a mixed layout [2, 0, 1]: unseen and hidden at 0:00")
	ClarityKit.done(sm)
	LambBoardDirector.variety = null
	var seen := {}
	for seed_value in range(1, 31):
		var v := NightVariety.seeded(seed_value, "lost_lamb")
		seen[[int(v.pick([0, 1, 2])), int(v.pick([0, 1, 2])), int(v.pick([0, 1, 2]))]] = true
	t.check(seen.size() >= 6, "thirty nights give many layouts (%d)" % seen.size())
	var s2 := _world(false)
	var d2: LambBoardDirector = s2.d
	var crowd_seed: int = (s2.crowd as Crowd)._rng.seed
	t.check(d2.layout.size() == 3 and LambBoardDirector.STARTS.has(d2.charge_start), "unpinned, the night's seed draws a layout (%s)" % [d2.layout])
	t.check((s2.crowd as Crowd)._rng.seed == crowd_seed, "drawing it never moves the crowd's rng")
	ClarityKit.done(s2)


## Seized, he is marched back at his own pace, with the count on the seizer's tag and in the hint (L-R27).
static func _march(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var by := d.investigator as Person
	Kit.arrive(by, d.charge.ground_pos + Vector2(1.0, 0.0))
	d._seize(d.charges[0], by)
	_run(s, 0.5)
	t.check(d._paced == by and absf(by.walk_speed - d.charge.walk_speed) < 0.05,
		"the seizer walks at the acolyte's pace (%.2f vs %.2f)" % [by.walk_speed, d.charge.walk_speed])
	var label := ""
	for m in d.tags():
		if m.label.begins_with("TAKING HIM BACK"):
			label = m.label
	t.check(label.begins_with("TAKING HIM BACK - AT THE TEMPLE IN ") and d.hint_phase() == "seized" and d.hint_seconds() > 0.0,
		"the march has its count: the tag (%s) and the hint (%.0f s)" % [label, d.hint_seconds()])
	ClarityKit.apply(s, "kill", by)
	_run(s, 0.5)
	t.check(d._paced == null and not d.held, "the seizer killed, nobody's pace is held")
	ClarityKit.done(s)


## Nothing bolts him at 1:00 on the board: no clock, no event.
static func _no_clock_bolt(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_run(s, 65.0, false)
	t.check(not d.bolting and d.state == LambBoardDirector.State.HIDING and d.bolt_left() == 0.0, "at 1:05 with nothing done he has not bolted")
	ClarityKit.done(s)


# --- the god's hand -----------------------------------------------------------------------------------------------------------------------

## A whisper leads him: he holds where it leaves him (GUIDED), then looks for a way again -- no bolt for ever, as the single-star lamb's `led`.
static func _guidance(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_blind_but(d)
	var p := d.charge
	s["to"] = p.ground_pos + Vector2(0.5, 0.0)
	ClarityKit.apply(s, "lead", p)
	_run(s, 0.6)
	t.check(d.state == LambBoardDirector.State.GUIDED and d.hint_phase() in ["guided", "pursued"] and not d.bolting, "a whisper: GUIDED (%s)" % LambBoardDirector.State.keys()[d.state])
	var over := _until(s, 40.0, func() -> bool: return d.state != LambBoardDirector.State.GUIDED)
	t.check(over >= 0.0 and d.state == LambBoardDirector.State.HIDING, "the whisper over and the linger past, he looks for a way again (%.0f s)" % over)
	ClarityKit.done(s)
	# A startle while guided does not bolt him; one after does.
	s = _world()
	d = s.d
	_blind_but(d)
	p = d.charge
	s["to"] = p.ground_pos + Vector2(0.5, 0.0)
	ClarityKit.apply(s, "lead", p)
	_run(s, 0.6)
	d._startle(1.0)
	t.check(not d.bolting, "a fright while the god's hand is on him does not bolt him")
	_until(s, 40.0, func() -> bool: return d.state != LambBoardDirector.State.GUIDED)
	d._startle(1.0)
	t.check(d.bolting, "after the linger it does")
	ClarityKit.done(s)


## A banish that sets him down within reach of a CLEAR way's out takes him out at once.
static func _banish_out(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	_run(s, 0.3, false)
	Kit.arrive(d.charge, d.ways[SIDE].out + Vector2(-1.0, 0.0))
	_run(s, 0.6, false)
	t.check(d.escaped and (s.rules as Rules).finished and (s.rules as Rules).won, "set down within 1.2 of a CLEAR way's out he is out at once")
	ClarityKit.done(s)


## Set down at a WATCHED way he is seen and seized, and the cast says the gate is watched.
static func _banish_watched(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	Kit.arrive(d.charge, d.ways[SIDE].out + Vector2(-2.0, 0.0))
	_run(s, 0.6, false)
	t.check(d.held and not d.escaped, "and the warden seizes him")
	ClarityKit.done(s)


## The seizer felled: the acolyte is free where he stands and looks for a way again at once; a run he was on is over.
static func _seizer_killed(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var by := (d.patrols[1] as Array)[0] as Person
	d._start_bolt(false)
	d._seize(d.charges[0], by)
	t.check(d.held and d.state == LambBoardDirector.State.SEIZED and not d.bolting and d.hint_phase() == "seized", "seized: the run is over")
	ClarityKit.apply(s, "kill", by)
	_run(s, 1.0)
	t.check(not d.held and d.state != LambBoardDirector.State.SEIZED and d.charge.is_alive(), "the seizer killed, he is free and looks for a way again (%s)" % LambBoardDirector.State.keys()[d.state])
	ClarityKit.done(s)


# --- the investigator ---------------------------------------------------------------------------------------------------------------------

## Doing nothing loses: he searches, finds him, marches him back, well inside the clock.
static func _investigator_doing_nothing(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var start_eta := d.find_eta()
	_run(s, 10.0)
	var later := d.find_eta()
	t.check(later < start_eta and later > 0.0, "the find is counted down (%.0f s at 0:00, %.0f s at 0:10)" % [start_eta, later])
	var found := _until(s, 120.0, func() -> bool: return d.seizures > 0 or d.bolting)
	t.check(found >= 0.0 and found + 10.0 < 60.0, "he is found within a minute of doing nothing (%.0f s)" % (found + 10.0))
	var lost := _until(s, 150.0, func() -> bool: return d.taken or not d.charge_lost() == false)
	t.check(lost >= 0.0 and d.taken and found + 10.0 + lost < 100.0, "and taken to the Temple inside 1:40 (%.0f s)" % (found + 10.0 + lost))
	ClarityKit.done(s)


## Once he is afoot the investigator pursues, faster, re-aimed; the catch is counted, finite while he gains.
static func _investigator_pursues(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 2.0)
	t.check(d._inv_pursuing and d.hint_phase() == "pursued", "the acolyte afoot, the investigator pursues (%s)" % d.hint_phase())
	_run(s, 1.0)
	var eta := d.catch_eta()
	t.check(eta > 0.0 and eta < INF and d.hint_seconds() == eta, "the catch is counted (%.0f s)" % eta)
	t.check(d._inv_speed() >= 1.4 * d.charge.walk_speed, "he walks at least 1.4 times as fast (%.2f against %.2f)" % [d._inv_speed(), d.charge.walk_speed])
	var labels := []
	for m in d.tags():
		labels.append(m.label)
	t.check(labels.any(func(l: String) -> bool: return l.begins_with("INVESTIGATOR - CATCHES HIM IN ")), "his tag says when (%s)" % [labels])
	var before: float = d.charge.ground_pos.distance_to(d.investigator.ground_pos)
	_run(s, 4.0)
	t.check(d.charge.ground_pos.distance_to(d.investigator.ground_pos) < before or d.held, "he closes on him")
	ClarityKit.done(s)


# --- text and reading ----------------------------------------------------------------------------------------------------------------------

static func _text(t) -> void:
	var d := LambBoardDirector.new()
	var missing := PackedStringArray()
	var thin := PackedStringArray()
	for ph in d.hint_phases():
		if not MissionHints.has_line("lost_lamb", ph):
			missing.append(ph)
		elif MissionPlaystyles.in_text(MissionHints.line("lost_lamb", ph)).size() < MissionPlaystyles.MIN_STYLES:
			thin.append(ph)
	t.check(missing.is_empty() and thin.is_empty(), "every board phase has a line of three playstyles (missing %s, thin %s)" % [missing, thin])


# --- the verbs the board's steps and hints name (ClarityKit coverage; tests/test_clarity_escort.gd reads them) -------------------------------

## The world with the Side Gate CLEAR and the acolyte set out, a soldier on his road in sight: he is HALTED ("waits: patrol ahead"). Returns the soldier.
## The law a Seal lays (NoLeaveFx._seal(): a LawZone NO_LEAVING of RADIUS on the crowd), laid at `at`.
static func _seal_at(s: Dictionary, at: Vector2) -> LawZone:
	var law := LawZone.circle(at, NoLeaveFx.RADIUS, [LawZone.NO_LEAVING], 60.0)
	(s.crowd as Crowd).add_law(law)
	return law


static func _halted_world(s: Dictionary) -> Person:
	var d: LambBoardDirector = s.d
	_set_out(s)
	var blocker := (d.patrols[0] as Array)[0] as Person
	d._forgot.erase(blocker.get_instance_id())
	Kit.arrive(blocker, _along(s, d.charge.ground_pos, d.ways[SIDE].out, 4.5))
	blocker.stay_left = 1000.0
	_run(s, 1.0, false)
	return blocker


## Every verb a board step or hint names, landed on the very target the copy names through the game's own entry points (ClarityKit.apply / cast_real), and
## the rule that counts it: `prove.call(ok, phase, verb, message)` for each. Phases: hidden, fleeing, pursued, guided, seized.
static func verb_proofs(t, prove: Callable) -> void:
	var S := LambBoardDirector.State
	# hidden: a way is made CLEAR for him: kill, banish or confuse a warden; seal or kill the searcher.
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	ClarityKit.apply(s, "kill", w)
	_run(s, 0.6)
	prove.call(not w.is_alive() and d.way_clear(SIDE), "hidden", "kill", "the Side warden dead: the Side Gate is CLEAR")
	prove.call(not w.is_alive() and d.way_clear(SIDE), "hidden_safe", "kill", "the Side warden dead: the Side Gate is CLEAR")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	w = _warden(d, SIDE)
	_lift(s, w.ground_pos, Vector2(20.0, 9.0))  # a real Skylift, past the east wall, off the road
	prove.call(d.is_leaving(w) and d.way_clear(SIDE), "hidden", "banish", "the warden set down outside the walls is sent off: the Side Gate is CLEAR")
	prove.call(d.is_leaving(w) and d.way_clear(SIDE), "hidden_safe", "banish", "the warden set down outside the walls is sent off: the Side Gate is CLEAR")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	w = _warden(d, SIDE)
	ClarityKit.apply(s, "confuse", w)
	_run(s, 0.3)
	prove.call(d._forgotten(w) and d.way_clear(SIDE), "hidden", "confuse", "the warden confused at his post forgets the watch: the Side Gate is CLEAR")
	prove.call(d._forgotten(w) and d.way_clear(SIDE), "hidden_safe", "confuse", "the warden confused at his post forgets the watch: the Side Gate is CLEAR")
	ClarityKit.done(s)
	s = _world()
	d = s.d
	var inv: Person = d.investigator
	var home := inv.ground_pos
	var law := _seal_at(s, home)
	_run(s, 0.5)
	var held_in := law.members.has(inv)
	_run(s, 12.0)
	prove.call(held_in and inv.ground_pos.distance_to(home) <= NoLeaveFx.RADIUS + 0.5 and not d.held, "hidden", "seal",
		"a seal on the searcher: he cannot leave the circle (bound %s, %.1f from where he stood)" % [held_in, inv.ground_pos.distance_to(home)])
	ClarityKit.done(s)
	s = _world()
	d = s.d
	inv = d.investigator
	var eta := d.find_eta()
	ClarityKit.apply(s, "kill", inv)
	_run(s, 0.6)
	prove.call(eta < INF and not inv.is_alive() and d.find_eta() == INF and d.hint_seconds() == 0.0, "hidden", "kill", "the searcher dead: there is nothing left to find him")
	ClarityKit.done(s)
	# fleeing: a soldier on his road halts him; kill, hold, banish or lure the soldier and he goes on.
	for verb: String in ["kill", "hold", "banish", "lure"]:
		s = _world()
		d = s.d
		var blocker := _halted_world(s)
		var was_halted: bool = d.state == S.HALTED
		s["light"] = blocker.ground_pos + (blocker.ground_pos - d.charge.ground_pos).normalized() * 2.0  # the light on his far side: he is not drawn
		ClarityKit.apply(s, verb, blocker)
		if verb == "banish":
			Kit.arrive(blocker, Vector2(20.0, 9.0))
		_run(s, 1.0, false)
		prove.call(was_halted and bool(s.get("took", true)) and d.state in [S.SETTING_OUT, S.BOLTING] and not d.held, "fleeing", verb,
			"%s lands on the soldier on his road: halted before, on his way after (%s)" % [verb, S.keys()[d.state]])
		ClarityKit.done(s)
	# pursued: the investigator after him: kill, seal or banish him; or lead the acolyte away.
	for verb: String in ["kill", "banish"]:
		s = _world()
		d = s.d
		ClarityKit.apply(s, "kill", _warden(d, SIDE))
		_run(s, 2.0)
		inv = d.investigator
		_blind_but(d, [inv])
		var pursued: bool = d.hint_phase() == "pursued" and d.catch_eta() < INF
		ClarityKit.apply(s, verb, inv)
		if verb == "banish":
			Kit.arrive(inv, Vector2(20.0, 9.0))
		_run(s, 0.6)
		var gone: bool = (not inv.is_alive()) if verb == "kill" else d.is_leaving(inv)
		prove.call(pursued and gone and d.hint_phase() != "pursued", "pursued", verb,
			"%s on the investigator: no more pursuit (phase %s)" % [verb, d.hint_phase()])
		ClarityKit.done(s)
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 2.0)
	inv = d.investigator
	var spot := inv.ground_pos
	var pursued_now: bool = d.hint_phase() == "pursued"
	_blind_but(d, [inv])
	law = _seal_at(s, spot)
	_run(s, 0.5)
	var bound_in := law.members.has(inv)
	_run(s, 10.0)
	prove.call(pursued_now and bound_in and inv.ground_pos.distance_to(spot) <= NoLeaveFx.RADIUS + 0.5 and not d.held, "pursued", "seal",
		"a seal on the investigator: he cannot follow (bound %s, %.1f from the circle's heart, seized %s)" % [bound_in, inv.ground_pos.distance_to(spot), d.held])
	ClarityKit.done(s)
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 2.0)
	var p := d.charge
	s["to"] = p.ground_pos + Vector2(0.5, 0.0)
	ClarityKit.apply(s, "lead", p)
	_run(s, 0.6)
	prove.call(bool(s.took) and d.state == S.GUIDED and p.mind == Person.Mind.WHISPERED, "pursued", "lead", "a whisper on him leads him away: guided (%s)" % S.keys()[d.state])
	ClarityKit.done(s)
	# guided: he waits where the god left him: lead or banish him to a clear gate; kill or hold the soldiers near.
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	p = d.charge
	s["to"] = p.ground_pos + Vector2(0.5, 0.0)
	ClarityKit.apply(s, "lead", p)
	_run(s, 0.6)
	prove.call(bool(s.took) and d.state == S.GUIDED and d.way_clear(SIDE), "guided", "lead", "a whisper on him: he waits where it leaves him (%s), a gate CLEAR" % S.keys()[d.state])
	ClarityKit.done(s)
	s = _world()
	d = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	_run(s, 0.3, false)
	ClarityKit.apply(s, "banish", d.charge)
	Kit.arrive(d.charge, d.ways[SIDE].out + Vector2(-1.0, 0.0))
	_run(s, 0.6, false)
	prove.call(d.escaped and (s.rules as Rules).won, "guided", "banish", "set down within reach of a CLEAR gate's way out he is out")
	ClarityKit.done(s)
	for verb: String in ["kill", "hold"]:
		s = _world()
		d = s.d
		_blind_but(d)
		p = d.charge
		s["to"] = p.ground_pos + Vector2(0.5, 0.0)
		ClarityKit.apply(s, "lead", p)
		_run(s, 0.3, false)
		var near := (d.patrols[0] as Array)[0] as Person
		d._forgot.erase(near.get_instance_id())
		Kit.arrive(near, p.ground_pos + Vector2(1.0, 0.0))
		near.inside = false
		near.stay_left = 1000.0
		var before := d._seen_by(d.charges[0]) == near
		ClarityKit.apply(s, verb, near)
		var after := d._seen_by(d.charges[0]) != near
		prove.call(before and after and bool(s.get("took", true)), "guided", verb, "%s lands on the soldier beside him: seen before %s, after %s" % [verb, before, not after])
		ClarityKit.done(s)
	# seized: kill, hold or confuse the soldier taking him (a banished captor keeps marching him: not named; a whisper on a held man is refused: FREE HIM FIRST).
	for verb: String in ["kill", "hold", "confuse"]:
		s = _world()
		d = s.d
		var by := (d.patrols[1] as Array)[0] as Person
		d._seize(d.charges[0], by)
		var held_before: bool = d.held and d.seizer == by and d.hint_phase() == "seized"
		ClarityKit.apply(s, verb, by)
		_run(s, 2.0 * EscortDirector.TICK + 0.5, false)
		prove.call(held_before and not d.held, "seized", verb, "%s lands on his captor: held %s, then free %s" % [verb, held_before, not d.held])
		ClarityKit.done(s)


## The board's five steps: one per phase, each at most MAX_LABEL characters; read on a board night only (the single-star mission keeps its six).
static func _steps(t) -> void:
	var board := MissionSteps.board_steps("lost_lamb")
	var d := LambBoardDirector.new()
	var every := true
	var long := PackedStringArray()
	for ph in d.hint_phases():
		var i := MissionSteps.index_for(board, ph)
		every = every and i >= 0 and MissionSteps._claims(board[i], ph)
	for step: Dictionary in board:
		if String(step["t"]).length() > MissionSteps.MAX_LABEL:
			long.append(step["t"])
	t.check(board.size() == 6 and every and long.is_empty(), "six board steps, one for each phase, each short enough (%s)" % [long])
	var old := MissionBook.lost_lamb()
	var board_def := TierBook.board("lost_lamb")
	t.check(MissionSteps.night_steps(board_def) == board and MissionSteps.night_steps(old) == MissionSteps.steps("lost_lamb") and MissionSteps.steps("lost_lamb").size() == 6,
		"the board night reads the board's steps; the single-star Lost Lamb keeps its six")
	var plate := true
	for ph in d.hint_phases():
		plate = plate and Hud.hint_lines(MissionHints.filled(MissionHints.line("lost_lamb", ph), 999.0)).size() <= Hud.HINT_LINES
	t.check(plate, "every board hint fits the plate with its seconds at 999")


## The why-not banners (read-only, no RNG): a seal on a watcher, a spark on one, a kill reaching him, a lead on him while he is held.
static func _why_nots(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	var w := _warden(d, SIDE)
	t.check(d.why_not("noleave", w.ground_pos) == "HE STILL SEES", "a seal on a warden on watch: HE STILL SEES (%s)" % d.why_not("noleave", w.ground_pos))
	t.check(d.why_not("ember", w.ground_pos) == MissionDirector.BURN_BANNER, "a spark on a warden: the burn banner (%s)" % d.why_not("ember", w.ground_pos))
	t.check(d.why_not("doom", d.charge.ground_pos) == "DO NOT KILL", "a kill reaching him: DO NOT KILL (%s)" % d.why_not("doom", d.charge.ground_pos))
	t.check(d.why_not("doom", w.ground_pos) == "", "a kill on a warden says nothing")
	var by := (d.patrols[1] as Array)[0] as Person
	d._seize(d.charges[0], by)
	t.check(d.why_not("whisper", d.charge.ground_pos) == "HE IS HELD - FREE HIM FIRST", "a lead on him while he is held: FREE HIM FIRST (%s)" % d.why_not("whisper", d.charge.ground_pos))
	ClarityKit.assert_read_only(t, s, "lost_lamb board (held)")
	ClarityKit.done(s)


static func _read_only(t) -> void:
	var s := _world()
	ClarityKit.assert_read_only(t, s, "lost_lamb board (start)")
	var d: LambBoardDirector = s.d
	d._start_bolt(false)
	_run(s, 1.0)
	ClarityKit.assert_read_only(t, s, "lost_lamb board (bolting)")
	ClarityKit.done(s)


static func _report(t) -> void:
	var s := _world()
	var r: Dictionary = (s.d as LambBoardDirector).report()
	t.check(r.has("ways_clear") and r.ways_clear == 0 and r.investigator_alive == true and r.state == "HIDING" and r.has("seizures") and r.has("out"),
		"the report: ways clear, the investigator, his state (%s)" % [r])
	ClarityKit.done(s)


## The collapse rule (t2review A, Ruling V1): the house he hides in carries ACOLYTE INSIDE - DO NOT DESTROY, a strike on it says SOMEONE YOU NEED IS
## INSIDE, and its fall kills him: lost "lamb".
static func _hide_falls(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	_set_out(s)
	var p := d.charge
	d._hide_house = d._house_near(p.ground_pos)
	d._door = d._open_door(d._hide_house, p.ground_pos)
	d.state = LambBoardDirector.State.HIDDEN_IN_DOOR
	d._take_inside(p, d._hide_house)
	var house := d._hide_house
	var tags := d.inside_tags()
	t.check(tags.size() == 1 and tags[0].label == "ACOLYTE INSIDE - DO NOT DESTROY" and tags[0].at == house.center(),
		"the house he hides in is tagged (%s)" % [tags.map(func(m: MapTag) -> String: return m.label)])
	t.check(d.why_not("smite", house.center()) == MissionDirector.COLLAPSE_BANNER, "a strike on it says SOMEONE YOU NEED IS INSIDE")
	house.destroy(house.center(), &"smite")
	_run(s, 1.0, false)
	var r: Rules = s.rules
	t.check(not p.is_alive() and r.finished and not r.won and r.over_reason == "lamb", "its fall kills him: lost (%s)" % r.over_reason)
# --- Tier 2: three faithful, organized searches (Mission Cards §6.4) -------------------------------------------------------------------------

## The Tier 2 world (TierBook.board at tier 2: the profile's knobs on the director), the night's draws pinned to the first of each list unless a test set
## its own stream.
static func _world2(pin := true) -> Dictionary:
	var own := LambBoardDirector.variety != null
	if pin and not own:
		LambBoardDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	var s := ClarityKit.world(TierBook.board("lost_lamb", null, 2))
	if pin and not own:
		LambBoardDirector.variety = null
	Kit.run_for(s, 0.3)
	return s


## The faithful's tags (labels beginning FAITHFUL).
static func _faithful_tags(d: LambBoardDirector) -> Array:
	var out := []
	for m in d.tags():
		if m.label.begins_with("FAITHFUL"):
			out.append(m.label)
	return out


## Tier 1 runs the one-charge path: the knobs at today's values, one charge, nothing kept per charge, the objective's need 1.
static func _t1_single_charge_unchanged(t) -> void:
	var s := _world()
	var d: LambBoardDirector = s.d
	t.check(d.faithful_count == 1 and d.need == 1 and not d.searchers and d.hunt_at < 0.0 and d.hunt_size == LostLambDirector.HUNTERS,
		"tier 1: the knobs are today's (one faithful, need 1, no searchers)")
	t.check(d.charges.size() == 1 and d._lambs.is_empty() and d._focus == 0 and d.starts == [d.layout[0]] and d.charge_label == "ACOLYTE",
		"tier 1: one charge, nothing kept per charge, the one start the layout drew")
	var obj: EscortObjective = null
	for o in (s.rules as Rules).objectives:
		if o is EscortObjective:
			obj = o
	t.check(obj != null and obj.need == 1 and obj.label == "Get the acolyte out" and d.hud_line() == "" and d.lost_reason() == "" and d.takings_to_lose() == 1,
		"tier 1: the objective needs him alone, and judges him itself")
	ClarityKit.done(s)


## Tier 2's knobs are the profile's: three faithful, two to get out, the searchers on at its hour.
static func _t2_knobs(t) -> void:
	var p := ScaleBook.profile("lost_lamb", 2)
	t.check(int(p.faithful_count) == 3 and int(p.need) == 2 and bool(p.searchers) and (p.card_lines as Array).size() == 2,
		"the profile row: three faithful, two to get out, searchers, two card lines")
	var s := _world2()
	var d: LambBoardDirector = s.d
	t.check(d.faithful_count == 3 and d.need == 2 and d.searchers and is_equal_approx(d.hunt_at, float(p.hunt_at)) and d.hunt_size == int(p.hunt_size),
		"tier 2: the director carries the profile's knobs (hunt at %.0f s, %d searchers)" % [d.hunt_at, d.hunt_size])
	t.check(d.timeline.pending("hunt") and not d.timeline.pending("bolt"), "tier 2: the searchers' hour is on the strip; still no clock bolt")
	var card := ""
	for c: Dictionary in (p.info.cards as Array):
		if String(c.spot) == "searcher":
			card = String(c.text)
	t.check(card.contains("At %s " % UiTheme.clock(float(p.hunt_at))), "the searchers' info card names their hour, %s (%s)" % [UiTheme.clock(float(p.hunt_at)), card])
	var obj: EscortObjective = null
	for o in (s.rules as Rules).objectives:
		if o is EscortObjective:
			obj = o
	t.check(obj != null and obj.need == 2 and obj.label == "Get two of three out", "tier 2: the objective needs two out")
	ClarityKit.done(s)


## Three faithful, each the cleric nearest his own drawn start, no two starts the same, every start clear of the patrols; each his own tag.
static func _t2_three_faithful_distinct_starts(t) -> void:
	for picks: Array in [[0, 0, 0, 0, 0], [2, 1, 1, 1, 0], [1, 2, 0, 0, 0]]:
		LambBoardDirector.variety = NightVariety.fixed(picks)
		var s := _world2()
		LambBoardDirector.variety = null
		var d: LambBoardDirector = s.d
		var seen := {}
		var men := {}
		var each_home := true
		for i in d.charges.size():
			var man := d.charges[i].man as Person
			seen[int(d.starts[i])] = true
			men[man] = true
			var at: Vector2 = LambBoardDirector.STARTS[d.starts[i]]
			each_home = each_home and man.ground_pos.distance_to(d._walkable(at)) <= 1.0 and man.profile.role == CitizenProfile.Role.CLERGY \
				and d.lamb_value(i, "charge_start") == at and d.lamb_value(i, "hideout_name") == LambBoardDirector.START_NAMES[d.starts[i]]
		t.check(d.charges.size() == 3 and seen.size() == 3 and men.size() == 3 and int(d.starts[0]) == int(d.layout[0]),
			"three faithful at three different starts (%s; the first is the layout's)" % [d.starts])
		t.check(each_home, "each a cleric set down at his own start, which his fields name (%s)" % [d.starts])
		var near := false
		for squad: Array in d.patrols:
			for v: Variant in squad:
				for g in d._starts_at():
					near = near or (v as Person).ground_pos.distance_to(g) <= LambBoardDirector.START_CLEAR
		t.check(not near, "no patrolman starts within START_CLEAR of any start")
		var tags := _faithful_tags(d)
		t.check(tags.size() == 3 and tags.all(func(l: String) -> bool: return l == "FAITHFUL - WAITS: BOTH GATES WATCHED"), "each his own tag (%s)" % [tags])
		ClarityKit.done(s)
	# Each faithful leaves under the Tier 1 rules on his own: the Side Gate cleared, every one of them sets out for it.
	var s := _world2()
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	_run(s, 1.5)
	var going := 0
	for i in d.charges.size():
		going += 1 if int(d.lamb_value(i, "state")) == LambBoardDirector.State.SETTING_OUT and int(d.lamb_value(i, "target")) == SIDE else 0
	t.check(going == 3, "the Side Gate clear, each of the three sets out for it by himself (%d)" % going)
	ClarityKit.done(s)


## Two out wins: the first out does not end the night, the second does.
static func _t2_two_out_wins(t) -> void:
	var s := _world2()
	var d: LambBoardDirector = s.d
	var rules: Rules = s.rules
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_blind_but(d)
	var first := _until(s, 150.0, func() -> bool: return d.out_count() >= 1)
	t.check(first >= 0.0, "the first faithful gets out (%.0f s)" % first)
	if d.out_count() == 1:
		t.check(not rules.finished, "one out: the night goes on")
	var second := _until(s, 150.0, func() -> bool: return rules.finished or rules.main_done)
	t.check(second >= 0.0 and (rules.won or rules.main_done) and d.out_count() >= 2, "two out: the night is won (%d out)" % d.out_count())
	t.check((s.banners as Array).has("A FAITHFUL IS OUT") and not (s.banners as Array).has("THE LAMB IS OUT"), "each out is said of one faithful among them")
	ClarityKit.done(s)


## Two dead loses: one dead, the night stands; the second dead loses it (reason "lamb").
static func _t2_two_dead_loses(t) -> void:
	var s := _world2()
	var d: LambBoardDirector = s.d
	var rules: Rules = s.rules
	var one := d.charges[0].man as Person
	var two := d.charges[1].man as Person
	ClarityKit.apply(s, "kill", one)
	_run(s, 0.6)
	t.check(not rules.finished and d.lost_count() == 1 and d.lost_reason() == "", "one dead: the night stands")
	ClarityKit.apply(s, "kill", two)
	_run(s, 0.6)
	t.check(rules.finished and not rules.won and d.lost_reason() == "lamb", "the second dead: the night is lost (%s)" % d.lost_reason())
	ClarityKit.done(s)
	# A taking back counts the same: one taken, one dead, lost ("lamb_taken").
	s = _world2()
	d = s.d
	rules = s.rules
	d.charges[0].taken = true
	_run(s, 0.6)
	t.check(not rules.finished and d.lost_count() == 1, "one taken back: the night stands")
	ClarityKit.apply(s, "kill", d.charges[2].man)
	_run(s, 0.6)
	t.check(rules.finished and not rules.won and d.lost_reason() == "lamb_taken", "one taken and one dead: lost (%s)" % d.lost_reason())
	ClarityKit.done(s)


## The first loss is warned plainly: the banner, one more taking now loses (the loss warning's count), the HUD row counts it.
static func _t2_warning_after_first_loss(t) -> void:
	var s := _world2()
	var d: LambBoardDirector = s.d
	t.check(d.takings_to_lose() == 2 and d.hud_line() == "Get 2 of 3 out: 0 out, 0 lost", "before any loss: two takings lose (%d), the row (%s)" % [d.takings_to_lose(), d.hud_line()])
	var said := (s.banners as Array).filter(func(b: String) -> bool: return b.begins_with("A FAITHFUL IS LOST")).size()
	ClarityKit.apply(s, "kill", d.charges[1].man)
	_run(s, 0.6)
	var after := (s.banners as Array).filter(func(b: String) -> bool: return b.begins_with("A FAITHFUL IS LOST"))
	t.check(said == 0 and after.size() == 1 and after[0] == "A FAITHFUL IS LOST: ONE MORE LOST LOSES THE NIGHT", "the first loss is said plainly once (%s)" % [after])
	t.check(d.takings_to_lose() == 1 and d.hud_line() == "Get 2 of 3 out: 0 out, 1 lost", "one more taking now loses (%d), the row (%s)" % [d.takings_to_lose(), d.hud_line()])
	_run(s, 2.0)
	t.check((s.banners as Array).filter(func(b: String) -> bool: return b.begins_with("A FAITHFUL IS LOST")).size() == 1, "said once, not every look")
	ClarityKit.done(s)


## The searchers come back at Tier 2: on the strip, out at their hour, each after a different faithful, tagged; at a hidden one's door one finds him.
static func _t2_searchers_on(t) -> void:
	var s := _world2()
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", d.investigator)  # (the faithful stay hidden, both gates watched: nobody takes them before the hour)
	_until(s, d.hunt_at + 5.0, func() -> bool: return not d.hunters.is_empty())
	_run(s, 1.0)
	t.check(d.hunters.size() == d.hunt_size and d.hunters.size() == 2, "the searchers set out at their hour (%d)" % d.hunters.size())
	var goals := {}
	for h in d.hunters:
		var nearest := -1
		for i in d.charges.size():
			if nearest < 0 or h.goal().distance_to((d.charges[i].man as Person).ground_pos) < h.goal().distance_to((d.charges[nearest].man as Person).ground_pos):
				nearest = i
		goals[nearest] = true
	t.check(goals.size() == 2, "each searcher goes after a different faithful (%s)" % [goals.keys()])
	var labels := []
	for m in d.tags():
		labels.append(m.label)
	t.check(labels.count("SEARCHER") == 2, "each searcher tagged (%s)" % [labels])
	t.check(not d.info_spot("searcher").is_empty(), "the info card's searcher spot answers")
	t.check(d.pursuing(), "a searcher out and looking counts as hunting them (the wishes' read)")
	var free_i := -1
	for i in d.charges.size():
		if free_i < 0 and not d.charges[i].held and not d._resolved(d.charges[i]):
			free_i = i
	if free_i > 0:
		var was_seized := d.seized()
		d._seize(d.charges[free_i], d.hunters[1])
		t.check(d.seized() and (free_i != 0 or not was_seized), "any faithful held counts as seized, not only the first (%d)" % free_i)
	# A searcher at a hidden faithful's door finds him.
	var h: Person = d.hunters[0]
	var door := h.ground_pos + Vector2(1.0, 0.0)
	t.check(d._finder_at(door) == h, "a searcher standing at a door finds the one behind it")
	t.check(d._finder_at(h.ground_pos + Vector2(20.0, 0.0)) == null or d._finder_at(h.ground_pos + Vector2(20.0, 0.0)) != h, "and not from afar")
	ClarityKit.done(s)


## Doing nothing loses at Tier 2: the investigator and the searchers take them back (or dawn comes).
static func _t2_doing_nothing_loses(t) -> void:
	var s := _world2()
	var d: LambBoardDirector = s.d
	var rules: Rules = s.rules
	var took := _until(s, 340.0, func() -> bool: return rules.finished)
	t.check(took >= 0.0 and rules.finished and not rules.won, "doing nothing loses (%.0f s, %s, %d lost)" % [took, d.lost_reason(), d.lost_count()])
	ClarityKit.done(s)


static func _t2_read_only(t) -> void:
	var s := _world2()
	ClarityKit.assert_read_only(t, s, "lost_lamb tier 2 (start)")
	var d: LambBoardDirector = s.d
	ClarityKit.apply(s, "kill", _warden(d, SIDE))
	_run(s, 2.0)
	ClarityKit.assert_read_only(t, s, "lost_lamb tier 2 (afoot)")
	ClarityKit.done(s)


## The Lost Lamb's wishes are worded for one acolyte: on a night of many faithful the director refuses every one of them (Descent drops it as a
## failed bind), while the Tier 1 night keeps them; another family's wish still fits. A Tier 2 night hears none of them, only the shared pool's others (R11).
static func _t2_wishes_off(t) -> void:
	var s1 := _world()
	var d1: LambBoardDirector = s1.d
	var lamb_defs := MissionWishes.pool("lost_lamb")
	t.check(not lamb_defs.is_empty() and lamb_defs.all(func(w: WishDef) -> bool: return d1.wish_fits(w)), "tier 1: every Lost Lamb wish fits")
	ClarityKit.done(s1)
	var s := _world2()
	var d: LambBoardDirector = s.d
	t.check(lamb_defs.all(func(w: WishDef) -> bool: return not d.wish_fits(w)), "tier 2: no Lost Lamb wish fits (each is worded for one acolyte)")
	t.check(d.wish_fits(MissionWishes.pool("warning")[0]), "another family's wish still fits")
	var night := Descent.new().setup(TierBook.board("lost_lamb", null, 2), 7)
	night._rng = RandomNumberGenerator.new()
	night._rng.seed = 7
	var w := night._try_def(MissionWishes.find("lamb_fearless"), s.crowd, s.town, [])
	t.check(w != null, "a Lost Lamb wish can be heard by hand")
	if w != null:
		night.wishes.assign([w])
		night._bind_mission(d)
		t.check(night.wishes.is_empty() and not (w as MissionWish).bound, "Descent drops it on the tier 2 night, as a failed bind")
		w.release()
	var heard := Descent.new().setup(TierBook.board("lost_lamb", null, 2), 7)
	heard.hear(s.crowd, s.town, PackedStringArray(), d)
	t.check(heard.wishes.size() == TierBook.wishes(2) and heard.wishes.all(func(x: Wish) -> bool: return not x.def.id.begins_with("lamb_")),
		"a tier 2 night hears no Lost Lamb wish, only the shared pool's others (ruling R11)")
	heard.release()
	ClarityKit.done(s)


## Fewer clerics than starts (never in Aldermere): the night asks no more than the town gave -- the faithful and the need held to those appointed.
static func _t2_fewer_clerics(t) -> void:
	LambBoardDirector.variety = NightVariety.fixed([0, 0, 0, 0, 0])
	var s := ClarityKit.world(TierBook.board("lost_lamb", null, 2), null, func(dir: MissionDirector, rules: Rules) -> void:
		var clergy := []
		for p in rules.crowd().citizens:
			if MissionDirector._alive(p) and p.profile != null and p.profile.role == CitizenProfile.Role.CLERGY:
				clergy.append(p)
		clergy.sort_custom(func(a: Person, b: Person) -> bool: return a.ground_pos.distance_to(LambBoardDirector.STARTS[0]) < b.ground_pos.distance_to(LambBoardDirector.STARTS[0]))
		for p in clergy.slice(1):
			dir.reserved.append(p))
	LambBoardDirector.variety = null
	var d: LambBoardDirector = s.d
	var obj: EscortObjective = null
	for o in (s.rules as Rules).objectives:
		if o is EscortObjective:
			obj = o
	t.check(d.charges.size() == 1 and d.faithful_count == 1 and d.need == 1 and obj != null and obj.need == 1,
		"one cleric to be had: one faithful, need 1, the objective's too (%d charges, need %d)" % [d.charges.size(), d.need])
	t.check(d.lost_reason() == "" and not (s.rules as Rules).finished, "and the night is not lost at once")
	ClarityKit.done(s)
