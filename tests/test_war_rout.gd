extends RefCounted
## The ending of a won battle (WarRout, design 2026-12-28): Halcyon's host runs west and no man stands on the barricade or in a hole, our men chase a few steps and cheer, nothing is counted, and the
## ending can be skipped, restarted or paused without leaving the time slow. Every other mission's ending is as it was.

const Kit := preload("res://tests/test_crusade_director.gd")
const TM := preload("res://tests/test_town_talk_mission.gd")
const DT := 0.1


static func run(t) -> void:
	_values(t)
	_rout(t)
	await _mission(t)


## One ending frame of a pocket battle: the figures' own frames, then the ending's.
static func _ending(s: Dictionary, seconds: float) -> void:
	var d: CrusadeDirector = s.d
	for i in roundi(seconds / DT):
		Person.frame_no += 1
		for p: Person in (s.crowd as Crowd).soldiers.duplicate():
			if is_instance_valid(p):
				p.frame(DT)
		d.ending_step(DT)


## The ground of every living man of `list`, figures and ranks, by who he is.
static func _men(lists: Array) -> Dictionary:
	var out := {}
	for list: Array in lists:
		for sq: WarSquad in list:
			for p in sq.members():
				if not p.parked and p.is_alive():
					out["p%d" % p.get_instance_id()] = p.ground_pos
			if sq.ranks != null:
				sq.ranks.refresh()
				for i in sq.ranks.size():
					if sq.ranks.is_living(i) and sq.ranks.shown(i):
						out["r%d.%d" % [sq.get_instance_id(), i]] = sq.ranks.pos[i]
	return out


static func _values(t) -> void:
	var plain := MissionDirector.new()
	t.check(plain.ending_seconds() == 0.0 and plain.ending_slow_seconds() == -1.0 and plain.ending_skip_after() == -1.0,
		"another mission's ending keeps its length, is slow all through and cannot be skipped")
	var s := Kit._world(1)
	var d: CrusadeDirector = s.d
	d.phase = CrusadeDirector.Phase.LOST
	t.check(d.ending_seconds() == 5.5 and d.ending_slow_seconds() == -1.0 and d.ending_skip_after() == -1.0, "a lost crusade ends as it did: 5.5 s, slow, no skip")
	d.ending_step(DT)
	t.check(d.rout == null, "and nobody routs")
	d.phase = CrusadeDirector.Phase.WON
	t.check(d.ending_seconds() == 8.0 and d.ending_slow_seconds() == 1.2 and d.ending_skip_after() == 1.5, "a won one plays 8 s, 1.2 slow, skipped from 1.5")
	Kit._done(s)


static func _rout(t) -> void:
	var s := Kit._world(1)
	var d: CrusadeDirector = s.d
	var rules: Rules = s.rules
	Kit._lay(d, {"stakes": 1, "barricade": 1})
	Kit._run(s, 110.0)
	t.check(d.phase == CrusadeDirector.Phase.BATTLE, "the battle still runs at 110 s")
	var dropped := [0]
	rules.hushed.connect(func() -> void: dropped[0] += 1)
	d._end(CrusadeDirector.Phase.WON, "broken")
	t.check(dropped[0] == 1 and (s.banners as Array).back() == CrusadeDirector.BANNER_WON, "the banners waiting are dropped and the win is said")
	for sq: WarSquad in d.halcyon + d.ours + d.host_reserve:
		sq.wake_all_rest()  # (the resting are figures for the count, as the rout makes them)
	var report := JSON.stringify(d.report())
	var theirs := _men([d.halcyon])
	var ours := _men([d.ours, d.host_reserve])
	var counts := [d.living(d.halcyon), d.living(d.ours) + d.living(d.host_reserve), d.morale.theirs, d.morale.ours]
	d.ending_step(0.0)  # (as Mission does, before another frame)
	t.check((s.crowd as Crowd)._field.rank_hosts.is_empty(), "no power that still burns finds a rank where it stood")
	_ending(s, 0.1)
	var early := d.rout._men.filter(func(m: WarRout.Man) -> bool: return m.does == WarRout.Do.FLEE and m.at != m.from).size()
	t.check(early > 0, "the front turns within 0.3 s as seen (%d)" % early)
	_ending(s, 2.9)
	var rout := d.rout
	t.check(rout != null, "the rout is on")
	var after := rout.positions(true)
	var west := 0
	var trapped := 0
	for g in after:
		trapped += 1 if rout.in_trap(g) else 0
	for m: WarRout.Man in rout._men:
		if m.does == WarRout.Do.FLEE or m.does == WarRout.Do.GONE:
			west += 1 if m.at.x < m.from.x - 0.05 else 0
	var keys := theirs.values()
	t.check(after.size() == keys.size() and after.size() > 100, "every living man of Halcyon's is in the rout (%d of %d)" % [after.size(), keys.size()])
	t.check(float(west) >= 0.9 * float(after.size()), "3 s in, at least 90%% of them are farther west (%d of %d)" % [west, after.size()])
	t.check(not rout._men.any(func(m: WarRout.Man) -> bool: return m.does == WarRout.Do.CHASE), "3 s after the win nobody still chases: they cheer")
	t.check(trapped == 0, "none stands on the barricade or in a hole (%d)" % trapped)
	_ending(s, 5.0)
	t.check(JSON.stringify(d.report()) == report, "8 s on, the report is the report of the win")
	t.check([d.living(d.halcyon), d.living(d.ours) + d.living(d.host_reserve), d.morale.theirs, d.morale.ours] == counts, "nobody dies and no spirit moves (%s, %s)" % [counts, [d.living(d.halcyon), d.living(d.ours) + d.living(d.host_reserve), d.morale.theirs, d.morale.ours]])
	var chased := 0
	var farthest := 0.0
	var cheered := 0
	var mine := 0
	for m: WarRout.Man in rout._men:
		if m.does == WarRout.Do.FLEE or m.does == WarRout.Do.GONE:
			continue
		mine += 1
		var gone := m.at.distance_to(m.from)
		farthest = maxf(farthest, gone)
		chased += 1 if gone > 0.3 else 0
		cheered += 1 if m.does == WarRout.Do.CHEER else 0
	t.check(mine == ours.size() and chased > 0 and farthest <= WarRout.CHASE + 0.1, "ours near the foe go after him, at most CHASE (%d of %d, %.1f)" % [chased, mine, farthest])
	t.check(cheered > mine / 2, "most of ours cheer (%d of %d)" % [cheered, mine])
	var shown := {}  # instance of a cheering man -> {[clip, frame, hop]: true}
	var camera := 0
	for i in 12:
		_ending(s, DT)
		for m: WarRout.Man in rout._men:
			if m.does == WarRout.Do.CHEER:
				if not shown.has(m):
					shown[m] = {}
				shown[m]["%d %d %d %d" % [m.anim, m.frame, int(m.hop), m.shout]] = true
	var pumping := 0
	for m: WarRout.Man in shown:
		pumping += 1 if shown[m].size() > 1 else 0
		camera += 1 if m.face == PeopleArt.Facing.SW or m.face == PeopleArt.Facing.SE else 0
	var share := float(pumping) / maxf(shown.size(), 1.0)
	var front := float(camera) / maxf(shown.size(), 1.0)
	t.check(share > 0.65 and share < 0.95, "cheering moves, and about one man in six stands still (%.2f move)" % share)
	t.check(front > 0.55 and front < 0.85, "about 70%% of them face the camera (%.2f)" % front)
	t.check(["militia_spear", "militia_archer", "shield_veteran"].all(func(d: String) -> bool: return int(PeopleArt.cheer_of(d).get("frames", 0)) == 4) and PeopleArt.cheer_of("zealot_brawler").is_empty(),
		"spearmen, archers and veterans have a 4-frame cheer clip, brawlers none")
	var half := Vector2(640, 360)
	t.check(WarMoments.follow_goal(Vector2.ZERO, Vector2(400, 100), half) == Vector2.ZERO, "with our line in view the view's middle is the host's rear")
	var goal := WarMoments.follow_goal(Vector2.ZERO, Vector2(700, 0), half)
	t.check(goal == Vector2(700.0 - half.x + WarMoments.FRONT_MARGIN.x, 0.0) and rout.rear() != Vector2.INF and rout.front() != Vector2.INF, "a host gone far stops the view where our front is at its edge")
	var errors := TM.Errors.new()
	OS.add_logger(errors)
	for m: WarRout.Man in rout._men:
		if m.figure and m.does != WarRout.Do.GONE:
			(m.p as Person).free()  # (a power still playing may take a figure away under the ending)
			break
	d.ending_step(DT)
	OS.remove_logger(errors)
	t.check(errors.seen.is_empty() and rout._bands.values().all(func(b: Node) -> bool: return b.men.all(func(m: WarRout.Man) -> bool: return not m.figure or is_instance_valid(m.p))),
		"a figure freed under the ending is nobody: never drawn (%s)" % [errors.seen.slice(0, 2)])
	Kit._done(s)
	_hud(t)


## A won battle's ending shows the win and nothing else.
static func _hud(t) -> void:
	var hud := Hud.new()
	hud.push_banner("WAITING")
	hud.hush()
	hud.push_banner("THE WIN")
	hud.push_banner("CHAIN!")
	hud.push_banner("why not", true)
	hud.push_subtitle("a line")
	t.check(hud.banners() == PackedStringArray(["THE WIN"]) and hud.subtitles().is_empty() and hud.all_tags().is_empty(), "the win's banner alone, no line, no tag (%s)" % hud.banners())
	hud.free()


## The ending a Mission plays: skipped, restarted or paused, the time runs as before and one result comes.
static func _mission(t) -> void:
	var m: Mission = await TM._start(t, MissionBook.WARNING)
	var results := [0]
	m.finished.connect(func(_r: Dictionary) -> void: results[0] += 1)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var stub := Stub.new()
	m._rules.director = stub
	m._play_ending("time")
	await t.process_frame
	m._unhandled_input(click)
	t.check(not m._ending_skip and results[0] == 0, "a click in the first second does nothing")
	t.check(Engine.time_scale < 1.0, "the ending begins in slow motion")
	m.process_mode = Node.PROCESS_MODE_DISABLED
	var held := m._ending_for
	for i in 5:
		await t.process_frame
	t.check(m._ending_for == held, "paused, the ending waits")
	m.process_mode = Node.PROCESS_MODE_INHERIT
	for i in 2000:
		if m._ending_for > 1.6:
			break
		await t.process_frame
	t.check(Engine.time_scale == 1.0 and stub.steps > 0, "after 1.2 s it runs at full speed and the director is stepped (%.2f)" % Engine.time_scale)
	var w := InputEventKey.new()
	w.physical_keycode = KEY_W
	w.pressed = true
	t.check(not m.skips_ending(w), "a pan key moves the view and skips nothing")
	m._unhandled_input(click)
	for i in 3:
		await t.process_frame
	t.check(results[0] == 1 and Engine.time_scale == 1.0, "a click then goes to the results, once (%d)" % results[0])
	m.start(PackedStringArray(), 7)
	var again := Stub.new()
	m._rules.director = again
	m._play_ending("time")
	await t.process_frame
	m.start(PackedStringArray(), 8)
	t.check(Engine.time_scale == 1.0, "a restart during the ending restores the time")
	var steps := again.steps
	for i in 5:
		await t.process_frame
	t.check(results[0] == 1 and again.steps == steps and Engine.time_scale == 1.0, "and the old ending neither reports nor steps any more")
	await TM._end(t, m)


class Stub extends MissionDirector:
	var steps := 0

	func ending_seconds() -> float:
		return 30.0

	func ending_slow_seconds() -> float:
		return 1.2

	func ending_skip_after() -> float:
		return 1.5

	func ending_step(_delta: float) -> void:
		steps += 1
