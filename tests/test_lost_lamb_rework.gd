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
	_detour_road(t)
	_bolt(t)
	_no_clock_bolt(t)
	_guidance(t)
	_banish_out(t)
	_banish_watched(t)
	_seizer_killed(t)
	_investigator_doing_nothing(t)
	_investigator_pursues(t)
	_text(t)
	_read_only(t)
	_report(t)
	Person.frame_no = -1


# --- worlds -------------------------------------------------------------------------------------------------------------------------------

static func _world() -> Dictionary:
	var s := ClarityKit.world(TierBook.board("lost_lamb"))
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
	t.check(LambBoardDirector.new().hint_phases() == PackedStringArray(["hidden", "fleeing", "pursued", "guided", "seized"])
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
	ClarityKit.apply(s, "banish", w)
	Kit.arrive(w, Vector2(20.0, 9.0))  # just past the east wall, away from the road off the map
	_run(s, 0.3)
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
	t.check(d.why_not("skylift", w.ground_pos) == "HE WILL FIND HIS WAY BACK", "a banish that leaves him inside the walls: HE WILL FIND HIS WAY BACK (%s)" % d.why_not("skylift", w.ground_pos))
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
	_run(s, 1.0, false)
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(d.state == LambBoardDirector.State.HALTED and tag == "ACOLYTE - WAITS: PATROL AHEAD", "a soldier ahead: he halts (%s, %s)" % [LambBoardDirector.State.keys()[d.state], tag])
	_run(s, 3.0, false)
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

## A death within BOLT_REACH makes him bolt for the nearest CLEAR way, else the nearer way, said in his tag; no timer.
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
	t.check(d.bolting and d.state == LambBoardDirector.State.BOLTING and (s.banners as Array).any(func(b: String) -> bool: return b.begins_with("HE BOLTS FOR THE")),
		"a death within 6 makes him bolt (%s)" % [(s.banners as Array)])
	var tag := ""
	for m in d.tags():
		if m.label.begins_with("ACOLYTE"):
			tag = m.label
	t.check(tag.begins_with("ACOLYTE - RUNS FOR THE ") and d.target == d._bolt_way and d._bolt_way == d._nearest_way(d.charge.ground_pos, [0, 1]),
		"with both ways watched he runs for the nearer (%s)" % tag)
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
	t.check(d.why_not("skylift", d.charge.ground_pos) == "THE GATE IS WATCHED", "a banish onto a watched way: THE GATE IS WATCHED (%s)" % d.why_not("skylift", d.charge.ground_pos))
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
	var before := d.charge.ground_pos.distance_to(d.investigator.ground_pos)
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
