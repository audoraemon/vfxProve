extends RefCounted
## The Trial's answer to Mission Talk (Task 2): who is who (TrialDirector.talk_cast()), which moments are true and when, the
## clothes of Hesta and the two Magistrates, and that the answer only reads. The world is test_trial.gd's.

const Trial := preload("res://tests/test_trial.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const Cat := TrialLedger.Cat

const MOMENTS: Array[StringName] = [&"before", &"cell", &"building", &"preach", &"crowd", &"built", &"judge_walks", &"judge_up",
	&"marched", &"square", &"trial", &"stuck", &"free", &"out", &"accuser_dead", &"accuser_gone", &"deputy_here", &"second_here",
	&"thrown", &"fell", &"raised", &"wrecked", &"fell_twice", &"crowd_back", &"hesta_dead"]
const ROLES: Array[StringName] = [&"accuser", &"magistrate", &"hesta", &"guard", &"warden", &"carpenter", &"crowd", &"witness"]


## Takes the man nearest the cell and makes him a farmer before the director takes him for Hesta.
class Picked extends TrialDirector:
	var pick: Person
	var pick_profile: CitizenProfile
	var roles := {}  # every citizen's role before the Magistrate was chosen, by instance id

	func _setup_magistrate(taken: Array) -> void:
		for p: Person in crowd.citizens:
			if p.profile != null:
				roles[p.get_instance_id()] = p.profile.role
		super(taken)

	func _setup_hesta(taken: Array) -> void:
		pick = _lay_near(cell_door, 1, taken)[0]
		pick.profile.role = CitizenProfile.Role.FARMER
		pick_profile = pick.profile
		super(taken)


static func run(t) -> void:
	_lists(t)
	_clothes(t)
	_start(t)
	_crowd_and_judge(t)
	_march_and_trial(t)
	_stuck(t)
	_free_and_out(t)
	_hesta_dead(t)
	_accuser_lost(t)
	_second_magistrate(t)
	_escaped(t)
	_set_out(t)
	_near_blow(t)
	_platform(t)
	_crowd_back(t)
	_freed_bodies(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: TrialDirector) -> TalkCast:
	var c := TalkCast.new()
	d.talk_cast(c)
	return c


static func _is(d: TrialDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: TrialDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


static func _lists(t) -> void:
	t.check(TrialDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(TrialDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	var moments: Array = TrialDirector.TALK_MOMENTS.duplicate()
	var bad := PackedStringArray()
	for moment: StringName in MOMENTS:
		bad.append_array(SceneText.problems({"when": moment, "kind": &"stage", "say": [[&"witness", "Words."]]},
			TrialDirector.TALK_ROLES, moments))
	t.check(bad.is_empty(), "SceneText accepts a row of every moment (%s)" % ", ".join(bad))


static func _clothes(t) -> void:
	var made := Picked.new()
	made.variety = NightVariety.fixed([0])
	var s := ClarityKit.world(MissionBook.trial(), made)
	var d := s.d as Picked
	t.check(d.hesta == d.pick and d.hesta.profile == d.pick_profile and d.hesta.profile.role == CitizenProfile.Role.FARMER,
		"the man nearest the cell is still the one chosen, his role and profile his own")
	t.check(d.hesta._design() == "resident_b" and TrialDirector.HESTA_LOOK == "resident_b", "Hesta wears resident_b (%s)" % d.hesta._design())
	t.check(d.magistrate._design() == "merchant_b" and TrialDirector.MAGISTRATE_LOOK == "merchant_b",
		"the Magistrate wears merchant_b (%s)" % d.magistrate._design())
	t.check(d.magistrate.profile.role == d.roles.get(d.magistrate.get_instance_id()), "his role is his own")
	Trial._kill(s, [d.magistrate], &"death", &"doom")
	Tier2Kit.run(s, 2.0)
	var second := d._slot(&"magistrate").repl as Person
	t.check(second != null and second._design() == "merchant_b" and second.design_wanted == "merchant_b",
		"the second Magistrate wears merchant_b")
	ClarityKit.done(s)


static func _start(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.6)
	var c := _cast(d)
	var true_now := c.now.keys()
	true_now.sort()
	var want: Array = [&"before", &"building", &"cell"]
	want.sort()
	t.check(true_now == want, "at the start: before, cell, building and nothing else (%s)" % [true_now])
	t.check(c.voices.get(&"hesta") == d.cell_door and not c.people.has(&"hesta") and c.near.get(&"witness") == d.cell_door,
		"Hesta is a voice at the cell door, a witness is sought there")
	t.check(_holds(d, &"accuser", [d.accuser]) and _holds(d, &"warden", d.escort_of_accuser) and _holds(d, &"carpenter", d.carpenters),
		"the Accuser, his two wardens, the two carpenters")
	t.check(not c.people.has(&"magistrate") and not c.people.has(&"guard") and not c.people.has(&"crowd"),
		"nobody indoors or not yet called has a role")
	t.check(is_inf(c.left), "no run, no time left")
	# before: the wardens gone, or the Accuser asleep, or set out.
	d.accuser.sleep(3.0)
	t.check(not _is(d, &"before"), "a sleeping Accuser does not stand at the Temple")
	d.accuser.wake()
	var was: Array[Vector2] = []
	for w in d.escort_of_accuser:
		was.append(w.ground_pos)
		Kit.arrive(w, w.ground_pos + Vector2(20.0, 0.0))
	t.check(not _is(d, &"before"), "no warden near: not before")
	for k in d.escort_of_accuser.size():
		Kit.arrive(d.escort_of_accuser[k], was[k])
	t.check(_is(d, &"before"), "before again")
	d.timeline._elapsed = TrialDirector.ACCUSER_AT
	t.check(not _is(d, &"before"), "from 1:30 it is not before")
	# building: asleep carpenters, then a finished platform.
	for p in d.carpenters:
		p.sleep(3.0)
	t.check(not _is(d, &"building"), "no carpenter works: not building")
	for p in d.carpenters:
		p.wake()
		p.go_duty(p.ground_pos)
	t.check(_is(d, &"building") and not _is(d, &"built"), "building, not yet built")
	d._work = d._work_need - 1.0
	t.check(not _is(d, &"built"), "a second of work short: not built")
	d._work = d._work_need
	t.check(_is(d, &"built") and not _is(d, &"building") and not _is(d, &"raised"), "finished: built, no longer building")
	# preach: from 1:30 at his place.
	Kit.arrive(d.accuser, d.accuser_stand)
	d.accuser.go_duty(d.accuser_stand)
	d.timeline._elapsed = TrialDirector.ACCUSER_AT - 0.1
	t.check(not _is(d, &"preach"), "before 1:30 he does not preach")
	d.timeline._elapsed = TrialDirector.ACCUSER_AT
	t.check(_is(d, &"preach"), "at 1:30 at his stand: preach")
	Kit.arrive(d.accuser, d.accuser_stand + Vector2(0.0, -TrialDirector.PRESENT_R - 1.0))
	t.check(not _is(d, &"preach"), "away from his stand: no preach")
	ClarityKit.done(s)


static func _crowd_and_judge(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	t.check(not _is(d, &"crowd"), "the crowd is not called yet")
	Trial._to(s, 130.0)
	var far := Vector2(-9.0, 12.0)
	for g in d.gathering:
		Kit.arrive(g, far)
	for k in 5:
		Kit.arrive(d.gathering[k], d._stand_of(d.gathering[k]))
	t.check(not _is(d, &"crowd") and _holds(d, &"crowd", d.gathering.slice(0, 5)), "five in the square: not a crowd yet")
	Kit.arrive(d.gathering[5], d._stand_of(d.gathering[5]))
	t.check(_is(d, &"crowd") and _holds(d, &"crowd", d.gathering.slice(0, 6)) and not _is(d, &"crowd_back"), "six in the square: crowd")
	# The Magistrate: indoors, then on his way, at his place, on the deck, thrown.
	var m := d.magistrate
	t.check(m.inside and not _is(d, &"judge_walks"), "indoors he does not walk")
	Trial._to(s, TrialDirector.MAGISTRATE_AT + 0.5)
	Kit.arrive(m, d.hall_door)
	t.check(not m.inside and _is(d, &"judge_walks") and _holds(d, &"magistrate", [m]), "out of the Hall, far from his stand: judge_walks")
	Kit.arrive(m, d.magistrate_stand)
	m.go_duty(d.magistrate_stand)
	t.check(not _is(d, &"judge_walks") and not _is(d, &"judge_up"), "at his stand: he neither walks nor is up")
	d._work = d._work_need
	Tier2Kit.run(s, 3.0)
	t.check(d.deck_man == m and _is(d, &"judge_up") and not _is(d, &"judge_walks") and not _is(d, &"thrown"), "on the deck: judge_up")
	d._throw_down(m)
	t.check(_is(d, &"thrown") and not _is(d, &"judge_up"), "thrown down and dazed: thrown")
	d.timeline._elapsed = d.clock() + TrialDirector.DAZE_SECONDS + 0.1
	t.check(not _is(d, &"thrown"), "the daze over: not thrown")
	ClarityKit.done(s)


static func _march_and_trial(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Trial._to(s, TrialDirector.MARCH_AT - 1.0)
	t.check(_is(d, &"cell") and not _is(d, &"marched"), "a second before 3:00 she is in the cell")
	Trial._to(s, TrialDirector.MARCH_AT + 1.0)
	var c := _cast(d)
	t.check(c.now.get(&"marched", false) and not c.now.get(&"cell", false) and not c.now.get(&"square", false), "marched out: marched")
	t.check(not c.voices.has(&"hesta") and _holds(d, &"hesta", [d.hesta]) and _holds(d, &"guard", d.escorts), "Hesta and her two guards have bodies")
	Kit.arrive(d.hesta, d.hesta_stand)
	for w in d.escorts:
		Kit.arrive(w, d.hesta_stand + Vector2(0.0, 0.5))
	t.check(_is(d, &"square") and not _is(d, &"marched") and not _is(d, &"trial"), "at her place: square")
	Trial._ready(s)
	t.check(_is(d, &"square") and not _is(d, &"trial"), "at 3:25 the trial does not run")
	Tier2Kit.run(s, 6.0)
	var run := _cast(d)
	t.check(d.trial_running() and run.now.get(&"trial", false) and not run.now.get(&"square", false) and not run.now.get(&"stuck", false),
		"the trial runs: trial, not square")
	t.check(is_equal_approx(run.left, d.trial_left() / (s.rules as Rules).clock_rate), "left is the trial's (%.2f)" % run.left)
	(s.rules as Rules).clock_rate = 2.0
	t.check(is_equal_approx(_cast(d).left, d.trial_left() / 2.0), "a faster clock: fewer real seconds left")
	ClarityKit.done(s)


static func _stuck(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	d._durable(Cat.PLACE, &"sky")
	d.timeline._elapsed = TrialDirector.TRIAL_AT - 0.1
	t.check(not _is(d, &"stuck"), "before 3:30 nobody waits")
	d.timeline._elapsed = TrialDirector.TRIAL_AT
	t.check(_is(d, &"stuck"), "from 3:30 with one condition gone: stuck")
	d._durable(Cat.CROWD, &"fire")
	t.check(not _is(d, &"stuck"), "the night won: not stuck")
	ClarityKit.done(s)


static func _free_and_out(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Trial._to(s, TrialDirector.MARCH_AT + 1.0)
	Kit.arrive(d.hesta, d.hesta_stand)
	t.check(not _is(d, &"free"), "her guards hold her")
	for w in d.escorts:
		(s.crowd as Crowd)._field.kill(w, &"fire")
	Tier2Kit.run(s, 0.3)
	var c := _cast(d)
	t.check(c.now.get(&"free", false) and not c.now.get(&"square", false) and not c.now.get(&"marched", false)
		and not c.now.get(&"out", false) and not c.people.has(&"guard"), "no guard left: free")
	Kit.arrive(d.hesta, ClarityKit.outside_point(d.hesta.ground_pos))
	Tier2Kit.run(s, 0.1)
	t.check(_is(d, &"out") and not _is(d, &"free") and _holds(d, &"hesta", [d.hesta]), "out of a gate: out, and she still has a voice of her own")
	Kit.free_body(s, d.hesta)
	t.check(_is(d, &"out") and not _is(d, &"hesta_dead") and not _cast(d).people.has(&"hesta"), "off the map and gone is not dead")
	ClarityKit.done(s)


static func _hesta_dead(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Trial._to(s, TrialDirector.MARCH_AT + 1.0)
	t.check(not _is(d, &"hesta_dead"), "alive")
	(s.crowd as Crowd)._field.kill(d.hesta, &"fire")
	var c := _cast(d)
	t.check(c.now.get(&"hesta_dead", false) and not c.people.has(&"hesta") and not c.now.get(&"marched", false), "killed: hesta_dead")
	Kit.free_body(s, d.hesta)
	t.check(_is(d, &"hesta_dead"), "her freed body is her death")
	ClarityKit.done(s)


static func _accuser_lost(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	var first := d.accuser
	t.check(not _is(d, &"accuser_dead") and not _is(d, &"accuser_gone") and not _is(d, &"deputy_here"), "he lives")
	Trial._kill(s, [first], &"death", &"doom")
	t.check(_is(d, &"accuser_dead") and not _is(d, &"accuser_gone") and not _cast(d).people.has(&"accuser"), "killed: accuser_dead")
	Tier2Kit.run(s, 2.0)
	var dep := d._slot(&"accuser").repl as Person
	t.check(not _is(d, &"deputy_here"), "the deputy is still on his way")
	Kit.free_body(s, first)
	t.check(_is(d, &"accuser_dead") and not _is(d, &"accuser_gone"), "a freed Accuser gives no error, and is dead")
	Tier2Kit.walk(s, 30.0)
	t.check(_is(d, &"deputy_here") and _holds(d, &"accuser", [dep]), "the deputy stands at his place and holds the role")
	Kit.arrive(dep, Vector2(-9.0, 12.0))
	t.check(not _is(d, &"deputy_here"), "away from his place: not here")
	ClarityKit.done(s)
	# Lost alive, and later off the map for good.
	s = Trial._world(0)
	d = Trial._d(s)
	Tier2Kit.run(s, 0.3)
	first = d.accuser
	Kit.arrive(first, ClarityKit.outside_point(first.ground_pos))
	t.check(_is(d, &"accuser_gone") and not _is(d, &"accuser_dead") and not _cast(d).people.has(&"accuser"), "outside the walls: accuser_gone")
	Tier2Kit.run(s, 0.6)
	Kit.free_body(s, first)
	Tier2Kit.run(s, 0.3)
	t.check(_is(d, &"accuser_gone") and not _is(d, &"accuser_dead"), "gone off the map for good: still gone, not dead")
	ClarityKit.done(s)


## How many of `crowd`'s `escaped` connections are `d`'s.
static func _hears(crowd: Crowd, d: TrialDirector) -> int:
	return crowd.escaped.get_connections().filter(func(c: Dictionary) -> bool: return (c.callable as Callable).get_object() == d).size()


## M-R25: an original who leaves the town alive by a gate or a boat (Crowd.escape()) is lost alive, though no step saw him outside.
static func _escaped(t) -> void:
	for role: StringName in [&"accuser", &"magistrate"]:
		var s := Trial._world(0)
		var d := Trial._d(s)
		Tier2Kit.run(s, 0.3)
		var crowd: Crowd = s.crowd
		var first: Person = d._slot(role).orig
		t.check(_hears(crowd, d) == 1, "the director hears who escapes")
		crowd.escape(first)
		crowd._field.remove(first)
		first.free()
		t.check(bool(d._slot(role).get("lost_alive", false)), "the %s is lost alive" % role)
		if role == &"accuser":
			Tier2Kit.run(s, 0.6)
			t.check(_is(d, &"accuser_gone") and not _is(d, &"accuser_dead"), "gone by boat: accuser_gone, not dead")
		d.teardown()
		t.check(_hears(crowd, d) == 0, "teardown lets the crowd go")
		ClarityKit.done(s)


## `before` ends the moment the Accuser has set out, though he still stands by the Temple.
static func _set_out(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	t.check(_is(d, &"before"), "before he sets out")
	d.timeline._elapsed = TrialDirector.ACCUSER_AT - 1.0
	Tier2Kit.run(s, 0.6)
	t.check(d._accuser_left and d.clock() < TrialDirector.ACCUSER_AT and not _is(d, &"before"), "set out: not before any more")
	t.check(d._who(d.accuser, d.accuser_from) == TrialDirector.Who.PRESENT, "while he still stands at his first place")
	ClarityKit.done(s)


## M-R27: once the crowd has gathered, a blow near the platform is felt in the Trial's talk; one far off is not.
static func _near_blow(t) -> void:
	var live := Settings.live_talk
	Settings.live_talk = true
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	t.check(_cast(d).places.is_empty(), "no place before the crowd has gathered")
	Trial._to(s, 130.0)
	t.check(_cast(d).places == [d.platform_at], "then the platform's place (%s)" % str(_cast(d).places))
	var crowd: Crowd = s.crowd
	var talk := MissionTalk.new().setup(null, crowd, 5)
	talk.rows = []
	talk.attach(d.rules)
	for case: Array in [[30.0, false, "30 units off: not felt"], [0.0, true, "at the platform: danger"]]:
		for i in 10:
			talk.step(0.05)
		crowd.danger_landed.emit("heaven", [d.platform_at + Vector2(case[0], 0.0)] as Array[Vector2], 2.0)
		for i in 10:
			talk.step(0.05)
		t.check((talk._casts[0] as TalkCast).now.get(&"danger", false) == case[1], case[2])
	talk.leave_town()
	talk.free()
	ClarityKit.done(s)
	Settings.live_talk = live


static func _second_magistrate(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	Trial._kill(s, [d.magistrate], &"death", &"doom")
	Tier2Kit.run(s, 2.0)
	var second := d._slot(&"magistrate").repl as Person
	t.check(not _is(d, &"second_here") and not _cast(d).people.has(&"magistrate"), "the second is still indoors")
	d._bring_out(second, Vector2(-9.0, 12.0))
	t.check(_is(d, &"judge_walks") and not _is(d, &"second_here") and _holds(d, &"magistrate", [second]), "the second walks")
	Kit.arrive(second, d.magistrate_stand)
	second.go_duty(d.magistrate_stand)
	t.check(_is(d, &"second_here") and not _is(d, &"judge_walks"), "the second at his place: second_here")
	d._work = d._work_need
	d.timeline._elapsed = 150.0
	Tier2Kit.run(s, 3.0)
	t.check(d.deck_man == second and _is(d, &"second_here") and _is(d, &"judge_up"), "on the deck he is still here")
	ClarityKit.done(s)


static func _platform(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	t.check(not _is(d, &"fell") and not _is(d, &"raised") and not _is(d, &"wrecked") and not _is(d, &"fell_twice"), "a whole platform")
	Tier2Kit.cast(s, "smite", d.platform.center())
	Tier2Kit.run(s, 3.0)
	t.check(_is(d, &"fell") and not _is(d, &"wrecked") and not _is(d, &"raised") and not _is(d, &"building"), "the first fall: fell")
	Tier2Kit.run(s, TrialDirector.REBUILD_START + 1.0)
	t.check(_is(d, &"raised") and not _is(d, &"fell") and not _is(d, &"built") and not _is(d, &"building"), "raised again")
	Tier2Kit.cast(s, "smite", d.platform.center())
	Tier2Kit.run(s, 3.0)
	t.check(_is(d, &"fell_twice") and not _is(d, &"fell") and not _is(d, &"wrecked") and not _is(d, &"raised"), "the second fall: fell_twice")
	ClarityKit.done(s)
	# No carpenter left: wrecked.
	s = Trial._world(1)
	d = Trial._d(s)
	for p in d.carpenters:
		(s.crowd as Crowd)._field.kill(p, &"fire")
	Tier2Kit.run(s, 0.3)
	t.check(not _is(d, &"wrecked") and not _cast(d).people.has(&"carpenter"), "no carpenters, the platform still up")
	d.platform.destroy(d.platform.center() + Vector2(-3.0, -3.0), &"blast")
	Tier2Kit.run(s, 0.1)
	t.check(_is(d, &"wrecked") and not _is(d, &"fell"), "no carpenter: wrecked at once, never fell")
	Tier2Kit.run(s, 3.0)
	t.check(_is(d, &"wrecked") and not _is(d, &"fell"), "and stays so")
	ClarityKit.done(s)
	# Too late to build again: wrecked, also before the director has sealed it.
	s = Trial._world(0)
	d = Trial._d(s)
	Trial._to(s, 190.0)
	d.platform.destroy(d.platform.center() + Vector2(-3.0, -3.0), &"blast")
	Tier2Kit.run(s, 0.1)
	t.check(not d._plat_sealed and _is(d, &"wrecked") and not _is(d, &"fell"), "too late: wrecked, never fell")
	ClarityKit.done(s)


static func _crowd_back(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Trial._to(s, 130.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	Tier2Kit.run(s, 0.5)
	t.check(not _is(d, &"crowd_back"), "the first crowd")
	Trial._kill(s, d.gathering.slice(0, 8), &"sky")
	Tier2Kit.run(s, 2.0 + TrialDirector.REGATHER_AFTER)
	for g in d.gathering:
		Kit.arrive(g, Vector2(-9.0, 12.0))
	for k in 5:
		Kit.arrive(d.gathering[k], d._stand_of(d.gathering[k]))
	t.check(d._regathered and not _is(d, &"crowd_back"), "called again, five back: not yet")
	Kit.arrive(d.gathering[5], d._stand_of(d.gathering[5]))
	t.check(_is(d, &"crowd_back"), "six back: crowd_back")
	ClarityKit.done(s)


## A freed body stays in the director's lists: the ask skips it and gives the others their roles.
static func _freed_bodies(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Tier2Kit.run(s, 0.3)
	Kit.free_body(s, d.escort_of_accuser[0])
	Kit.free_body(s, d.carpenters[0])
	t.check(_holds(d, &"warden", [d.escort_of_accuser[1]]) and _holds(d, &"carpenter", [d.carpenters[1]]) and _is(d, &"before"),
		"a freed warden and carpenter are skipped")
	Trial._to(s, TrialDirector.MARCH_AT + 1.0)
	for g in d.gathering:
		Kit.arrive(g, d._stand_of(g))
	var in_square := _cast(d).people.get(&"crowd", []).size() as int
	Kit.free_body(s, d.gathering[0])
	Kit.free_body(s, d.escorts[0])
	t.check(_cast(d).people.get(&"crowd", []).size() == in_square - 1 and _holds(d, &"guard", [d.escorts[1]]),
		"a freed guard and crowd member too")
	ClarityKit.done(s)


## Everything the director holds that a read could change, as text.
static func _private(d: TrialDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out


static func _tag_texts(d: TrialDirector) -> Array:
	return d.tags().map(func(m: MapTag) -> String: return m.label)


static func _read_only(t) -> void:
	var s := Trial._world(0)
	var d := Trial._d(s)
	Trial._ready(s)
	Tier2Kit.run(s, 3.0)
	var vars := _private(d)
	var report := str(d.report())
	var tags := _tag_texts(d)
	var before := ClarityKit.snapshot(s)
	var events := d.witness_log.events().size()
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and _tag_texts(d) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == events, "nor the world")
	ClarityKit.done(s)
