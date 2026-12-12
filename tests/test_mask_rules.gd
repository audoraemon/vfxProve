extends RefCounted
## The Mask's ledger (Tier 2 plan 2, Task 3A): pure logic over hand-built groups of Person.

var _groups: Array = []
var _roles: Dictionary = {}
var _all: Array[Person] = []


## 4 groups of 3: [timid, aloof, X] where X is the Eye in groups 0 and 1, plain in 2 and 3.
func _make() -> MaskLedger:
	_free_all()
	for g in 4:
		var m: Array[Person] = []
		var rs := [MaskLedger.Role.TIMID, MaskLedger.Role.ALOOF, MaskLedger.Role.EYE if g < 2 else MaskLedger.Role.PLAIN]
		for r in rs:
			var p := Person.new()
			_all.append(p)
			m.append(p)
			_roles[p.get_instance_id()] = r
		_groups.append(m)
	return MaskLedger.new().setup(_groups, _roles)


func _free_all() -> void:
	for p in _all:
		p.free()
	_all.clear()
	_groups = []
	_roles = {}


func _seen(group: int, n: int = 3) -> Array[Person]:
	var out: Array[Person] = []
	for i in n:
		out.append(_groups[group][i])
	return out


func _cands(l: MaskLedger, g: int) -> Array[Person]:
	return l.candidates(g)


static func run(t) -> void:
	var s := new()
	var l := s._make()
	var r := l.test(0, &"fear", &"sky", s._seen(0))
	var c := l.candidates(0)
	t.check(r.result == &"tested" and c.size() == 2 and c.has(s._groups[0][0]) and c.has(s._groups[0][2]),
		"fear alone leaves the Eye and the timid one")
	t.check(r.reactions[s._groups[0][0].get_instance_id()] == &"temple" and r.reactions[s._groups[0][1].get_instance_id()] == &"home",
		"fear reactions follow REACT")
	t.check(not l.unmasked(s._groups[0][2]), "one test alone unmasks nobody")

	l = s._make()
	r = l.test(0, &"wonder", &"death", s._seen(0))
	c = l.candidates(0)
	t.check(c.size() == 2 and c.has(s._groups[0][1]) and c.has(s._groups[0][2]), "wonder alone leaves the Eye and the aloof one")

	l = s._make()
	l.test(0, &"fear", &"sky", s._seen(0))
	r = l.test(0, &"wonder", &"death", s._seen(0))
	c = l.candidates(0)
	t.check(r.result == &"tested" and c.size() == 1 and c[0] == s._groups[0][2] and l.unmasked(s._groups[0][2]),
		"fear then wonder, two kinds: only the Eye, unmasked")
	t.check(not l.unmasked(s._groups[0][0]) and not l.unmasked(s._groups[1][2]) and l.cleared(s._groups[0][0]) and not l.cleared(s._groups[0][2]),
		"only that one is unmasked; the timid one is cleared; other groups untouched")
	l.test(0, &"fear", &"fire", s._seen(0))
	t.check(l.unmasked(s._groups[0][2]) and l.cleared(s._groups[0][1]), "a cleared suspect stays cleared for good")

	l = s._make()
	l.test(0, &"fear", &"death", s._seen(0))
	r = l.test(0, &"wonder", &"death", s._seen(0))
	t.check(r.result == &"same_kind" and r.reactions.is_empty() and l.candidates(0).size() == 2 and not l.unmasked(s._groups[0][2]),
		"fear and wonder of one kind: the second is same_kind, nobody unmasked")
	r = l.test(0, &"fear", &"death", s._seen(0))
	t.check(r.result == &"same_kind", "a repeat of the same test and kind is same_kind too")

	l = s._make()
	l.test(2, &"fear", &"sky", s._seen(2))
	l.test(2, &"wonder", &"death", s._seen(2))
	t.check(l.candidates(2).is_empty() and not l.unmasked(s._groups[2][0]) and not l.unmasked(s._groups[2][2]),
		"a group with no Eye: after both tests, nobody left")

	l = s._make()
	r = l.test(0, &"fear", &"sky", s._seen(0, 1))
	t.check(r.result == &"too_few" and r.reactions.is_empty() and l.candidates(0).size() == 3, "fewer than all of a group saw it: too_few")
	r = l.test(0, &"fear", &"sky", s._seen(0, 2))
	t.check(r.result == &"too_few" and not l.has_seen(0, &"sky") and not l.tested(0, &"fear"), "R27: 2 of 3 is too_few too, and uses nothing up")
	r = l.test(0, &"fear", &"sky", s._seen(0))
	t.check(r.result == &"tested" and l.has_seen(0, &"sky"), "all three: tested, the kind used")

	# R27: a test one member missed does not count; the same kind later, seen by all, still does, and the Eye is unmasked
	l = s._make()
	l.test(0, &"fear", &"plague", [s._groups[0][0], s._groups[0][1]] as Array[Person])  # the Eye (slot 2) was a step away
	l.test(0, &"wonder", &"death", s._seen(0))
	t.check(not l.unmasked(s._groups[0][2]), "R27: after one missed fear test and a wonder test, no proof yet")
	l.test(0, &"fear", &"plague", s._seen(0))
	t.check(l.unmasked(s._groups[0][2]), "R27: the same fear kind again, seen by all, counts and unmasks the Eye")

	# R30: a member inside (an innocent who walked into the Temple) is left out like a dead one
	l = s._make()
	(s._groups[0][0] as Person).inside = true
	t.check(l.test(0, &"fear", &"sky", [s._groups[0][1], s._groups[0][2]] as Array[Person]).result == &"tested",
		"R30: the two outside members seeing it counts while the third is inside")
	l = s._make()
	for p: Person in s._groups[0]:
		p.inside = true
	t.check(l.test(0, &"fear", &"sky", s._seen(0)).result == &"too_few", "R30: nobody outside: too_few")

	# a member who died is nobody: the living two seeing it is all of them
	l = s._make()
	var dead: Person = s._groups[1][1]
	dead.state = DummyEnemy.State.DEAD
	t.check(l.test(1, &"fear", &"sky", [s._groups[1][0], s._groups[1][2]] as Array[Person]).result == &"tested", "R27: the living members seeing it is enough")

	l = s._make()
	t.check(l.test(0, &"fear", &"", s._seen(0)).result == &"no_kind" and l.candidates(0).size() == 3, "cloak: no_kind")
	t.check(l.test(0, &"fear", SignKinds.of("cloak"), s._seen(0)).result == &"no_kind", "the cloak key has no kind")

	l = s._make()
	var both: Array[Person] = s._seen(0)
	both.append_array(s._seen(1))
	var a := l.test(0, &"fear", &"sky", both)
	var b := l.test(1, &"fear", &"sky", both)
	t.check(a.result == &"tested" and b.result == &"tested" and l.candidates(0).size() == 2 and l.candidates(1).size() == 2
		and l.candidates(2).size() == 3, "one event seen by two groups tests each once, and no one else")
	t.check(l.test(0, &"wonder", &"sky", both).result == &"same_kind" and l.test(1, &"wonder", &"death", both).result == &"tested",
		"each group keeps its own kinds")

	# an innocent who saw neither test is never flagged by elimination
	l = s._make()
	var two: Array[Person] = [s._groups[2][0], s._groups[2][1]]
	t.check(l.test(2, &"fear", &"sky", two).result == &"too_few" and l.candidates(2).size() == 3 and not l.unmasked(s._groups[2][2]),
		"R27: an unseen suspect leaves the test uncounted, so nobody is left by elimination")

	# a member freed since the last test (a killed suspect's body) is nobody: reads of the group do not touch him
	l = s._make()
	var gone: Person = s._groups[0][1]
	s._all.erase(gone)
	gone.free()
	t.check(l.candidates(0).size() == 2 and not l.unmasked(s._groups[0][0]) and l.candidates(1).size() == 3,
		"a freed member is left out of candidates and unmasked reads without an error")

	# R20, R21: a wall (WALL) is a fear of its own kind and a lift (VANISHING) a wonder of its own: Decree's and Passage's tests unmask
	l = s._make()
	l.test(0, &"fear", &"wall", s._seen(0))
	r = l.test(0, &"wonder", &"vanishing", s._seen(0))
	t.check(r.result == &"tested" and l.unmasked(s._groups[0][2]) and l.masked(s._groups[0][0]) and not l.masked(s._groups[0][2]),
		"walled in (WALL) and shown a lift (VANISHING): the Eye is unmasked; the cleared stay masked (R19 reads masked())")
	t.check(l.tested(0, &"fear") and l.tested(0, &"wonder") and not l.tested(1, &"fear"), "tested() reads which tests a group has had")

	s._free_all()
	_director_rules(t)


# --- the director's rules (Tier 2 review, Task B1: the mask comes off, a wrong kill costs, the ward) ---

const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")


static func _world(layout := 0, eye_plan := 0, role_plan := 0) -> Dictionary:
	var v := NightVariety.fixed([layout, eye_plan, role_plan, 0])
	return ClarityKit.world(MissionBook.mask(), null, func(d: MissionDirector, _r: Rules) -> void: (d as MaskDirector).variety = v)


static func _of(d: MaskDirector, g: int, role: int) -> Person:
	for p: Person in d.groups[g]:
		if d.ledger._roles.get(p.get_instance_id(), -1) == role:
			return p
	return null


static func _alive(v: Variant) -> bool:
	return is_instance_valid(v) and (v as Person).is_alive()


## `p` taken far from everyone (a quiet corner of the town, `at`), as though he walked there: no jump, no group in sight.
static func _alone(d: MaskDirector, p: Person, at: Vector2) -> void:
	Kit.arrive(p, at)
	p.go_duty(at)
	d._last_pos[p.get_instance_id()] = at


## A quiet corner: open ground far from every group, keeper and onlooker of the night.
static func _corner(s: Dictionary, k := 0) -> Vector2:
	var d := s.d as MaskDirector
	var crowd: Crowd = s.crowd
	var best := Vector2.INF
	var best_d := -1.0
	for x in range(-14, 15, 2):
		for y in range(-14, 15, 2):
			var g := Vector2(float(x), float(y))
			if not crowd._grid.walkable(g) or Walls.outside(g) or crowd._grid.path(g, d.lantern_door()).is_empty():
				continue
			var m := INF
			for v: Variant in d.suspects + d.all_keepers() + d.all_onlookers():
				if _alive(v):
					m = minf(m, (v as Person).ground_pos.distance_to(g))
			if m > best_d and (k == 0 or best == Vector2.INF or g.distance_to(best) > 8.0):
				best_d = m
				best = g
	return best


static func _director_rules(t) -> void:
	_kill_masked(t)
	_innocent_warns(t)
	_leave_sooner(t)
	_no_cost(t)
	_lifted_innocent(t)
	_masked_eye_stopped(t)
	_unmasked_unseen(t)
	_ward(t)
	_ward_other_kind(t)
	_spared_then_led(t)
	_one_strike(t)
	_one_lift(t)
	_one_pit(t)
	_pit_ward(t)
	_pit_escort(t)
	_enthrall_before_escort(t)
	_enthrall_pair(t)
	_may_be_innocent(t)
	_unseen_innocent(t)
	_sign_tests(t)
	Person.frame_no = -1


## R19/R25 are gone: a masked suspect dies of a strike like anyone (and an Eye too).
static func _kill_masked(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var g := d.group_of(d.eyes[0])
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	(s.crowd as Crowd)._field.kill(timid, &"doom", timid.ground_pos)
	Tier2Kit.walk(s, 0.5)
	t.check(not _alive(timid), "a masked suspect can be killed (no shrug)")
	t.check(not d.has_method("keeps_alive") or not d.keeps_alive(d.eyes[0]), "no suspect is kept alive (keeps_alive gone)")
	t.check(not (MaskDirector as GDScript).get_script_constant_map().has("MASK_BANNER"), "MASK_BANNER is gone")
	ClarityKit.done(s)


## An innocent's death seen by an Eye's group warns both Eyes at once (once, banner AN INNOCENT); a second one bannered no more.
static func _innocent_warns(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var g := d.group_of(d.eyes[0])
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	Tier2Kit.cast(s, "doom", timid.ground_pos + (timid.ground_pos - d.stop_point(g)).normalized() * 0.4)
	Tier2Kit.walk(s, 2.5)
	var banners: Array = s.banners
	t.check(not _alive(timid) and d.warned_eye(d.eyes[0]) and d.warned_eye(d.eyes[1]) and banners.count(MaskDirector.INNOCENT_BANNER) == 1,
		"an innocent's death warns both Eyes once, banner AN INNOCENT (%s)" % [banners])
	t.check(d.warded(d.eyes[0]).has(&"death") and d.warded(d.eyes[1]).has(&"death"), "both are warded against the killing kind (DEATH)")
	(s.crowd as Crowd)._field.kill(aloof, &"doom", aloof.ground_pos)
	Tier2Kit.walk(s, 2.5)
	t.check((s.banners as Array).count(MaskDirector.INNOCENT_BANNER) == 1 and d.innocents_killed() == 2, "a second innocent's death warns no one anew")
	ClarityKit.done(s)


## Each innocent killed moves the walk-out LEAVE_STEP sooner, never sooner than the clock + LEAVE_WARN; the leave event moves with it.
static func _leave_sooner(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	Tier2Kit.walk(s, 1.0)
	t.check(is_equal_approx(d.leave_at(), MaskDirector.LEAVE_AT), "the walk-out at 3:00 to begin with")
	var inn: Array[Person] = []
	for v: Variant in d.suspects:
		if not d.eyes.has(v):
			inn.append(v as Person)
	(s.crowd as Crowd)._field.kill(inn[0], &"doom", inn[0].ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(is_equal_approx(d.leave_at(), MaskDirector.LEAVE_AT - MaskDirector.LEAVE_STEP) and (s.banners as Array).has(MaskDirector.SOONER_BANNER)
		and is_equal_approx(d.timeline.seconds_to("leave"), d.leave_at() - d.timeline.elapsed()),
		"each innocent killed moves LEAVE_AT 60 s sooner (%.1f), the timeline's leave with it" % d.leave_at())
	(s.crowd as Crowd)._field.kill(inn[1], &"doom", inn[1].ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(is_equal_approx(d.leave_at(), MaskDirector.LEAVE_AT - 2.0 * MaskDirector.LEAVE_STEP), "two: 60 s into the night (%.1f)" % d.leave_at())
	(s.crowd as Crowd)._field.kill(inn[2], &"doom", inn[2].ground_pos)
	Tier2Kit.walk(s, 0.5)
	var now := d.timeline.elapsed()
	t.check(d.leave_at() >= now + MaskDirector.LEAVE_WARN - 0.6 and d.leave_at() < 60.0, "never sooner than now + 10 (%.1f at %.1f)" % [d.leave_at(), now])
	Tier2Kit.walk(s, MaskDirector.LEAVE_WARN + 1.0)
	t.check(d.departed(), "and the walk-out comes then")
	ClarityKit.done(s)


## A wound, a burn (while he burns), sickness, illness or a hold on an innocent costs nothing.
static func _no_cost(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var g := 2  # a group with no Eye (EYE_PLANS[0] = [0, 1])
	var timid := _of(d, g, MaskLedger.Role.TIMID)
	var aloof := _of(d, g, MaskLedger.Role.ALOOF)
	var third: Person = null
	for p: Person in d.groups[g]:
		if p != timid and p != aloof:
			third = p
	timid.health -= 0.3
	aloof.infect(20.0)
	third.make_ill(20.0)
	Tier2Kit.walk(s, 1.0)
	timid.sleep(5.0)
	Tier2Kit.walk(s, 2.0)
	(s.crowd as Crowd).burn(aloof, 1.0, aloof.ground_pos)
	Tier2Kit.walk(s, 0.5)
	var burnt := aloof.burning()
	aloof.statuses.erase(Burning.STATUS)
	Tier2Kit.walk(s, 2.0)
	t.check(burnt and d.innocents_killed() == 0 and not d.warned() and is_equal_approx(d.leave_at(), MaskDirector.LEAVE_AT),
		"a wound, a burn, sickness or a hold on an innocent costs nothing (%d, %.0f)" % [d.innocents_killed(), d.leave_at()])
	ClarityKit.done(s)


## An innocent lifted out of the walls counts as killed (and one past the walls by his own flight does not, R22).
static func _lifted_innocent(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var inn := _of(d, 2, MaskLedger.Role.TIMID)
	_alone(d, inn, _corner(s))
	Tier2Kit.walk(s, 0.5)
	Tier2Kit.cast(s, "skylift", inn.ground_pos, {"to": ClarityKit.outside_point(inn.ground_pos)})
	Tier2Kit.walk(s, SkyliftFx.T_TAKE + 1.5)
	t.check(Walls.outside(inn.ground_pos) and d.innocents_killed() == 1 and d.leave_at() < MaskDirector.LEAVE_AT,
		"an innocent lifted out of the walls counts as killed (%d)" % d.innocents_killed())
	ClarityKit.done(s)


## A masked Eye stopped warns the other at once, seen or not; the other is warded against the stopping kind.
static func _masked_eye_stopped(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(a, &"doom", a.ground_pos)
	Tier2Kit.walk(s, 0.5)
	t.check(d.stopped(a) and d.warned_eye(b) and (s.banners as Array).has(MaskDirector.UNMASKED_BANNER) and d.warded(b).has(&"death"),
		"a masked Eye stopped warns the other, seen or not, warded against that kind (%s)" % [d.warded(b)])
	ClarityKit.done(s)


## An unmasked Eye stopped where no group of the other Eye sees it warns no one.
static func _unmasked_unseen(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var g := d.group_of(a)
	var seen: Array[Person] = []
	for p: Person in d.groups[g]:
		seen.append(p)
	d.ledger.test(g, &"fear", &"sky", seen)
	d.ledger.test(g, &"wonder", &"death", seen)
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(a, &"doom", a.ground_pos)
	Tier2Kit.walk(s, 2.5)
	t.check(d.stopped(a) and not d.warned() and not (s.banners as Array).has(MaskDirector.UNMASKED_BANNER), "an unmasked Eye stopped unseen warns no one")
	ClarityKit.done(s)


## A warned Eye's ward: an act of a warded kind does nothing to him -- a death spared (wide, single, and one no cast claims), a hold
## shaken off, a lift undone.
static func _ward(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(a, &"doom", a.ground_pos)
	Tier2Kit.walk(s, 26.0)
	t.check(d.warned_eye(b) and d.warded(b) == ([&"death"] as Array[StringName]), "the other runs, warded against DEATH (%s)" % [d.warded(b)])
	Tier2Kit.cast(s, "doom", b.ground_pos)
	Tier2Kit.walk(s, 1.5)
	t.check(_alive(b) and not d.stopped(b) and (s.banners as Array).has(MaskDirector.WARD_BANNER), "a Doom on him and his escort: death spared (the ward)")
	(s.crowd as Crowd)._field.kill(b, &"doom", b.ground_pos)
	t.check(_alive(b), "and a death of that kind no cast claims too")
	d._add_ward(b, [&"fire", &"trance", &"vanishing"] as Array[StringName])
	(s.crowd as Crowd)._field.kill(b, &"fire", b.ground_pos)
	t.check(_alive(b), "a warded FIRE: a fire death no cast claims is spared")
	for w in d.escort_of(b):
		Kit.arrive(w, w.ground_pos + Vector2(6.0, 0.0))  # the escort away: no R4a shield, only the ward
	b.sleep(30.0)
	Tier2Kit.walk(s, 0.6)
	t.check(not b.is_asleep(), "a warded TRANCE: a hold shaken off without his escort")
	var at := b.ground_pos
	Tier2Kit.cast(s, "skylift", b.ground_pos, {"to": ClarityKit.outside_point(b.ground_pos)})
	Tier2Kit.walk(s, SkyliftFx.T_TAKE + 1.0)
	t.check(not Walls.outside(b.ground_pos) and b.ground_pos.distance_to(at) < 3.0 and not d.stopped(b), "a warded VANISHING: a lift undone")
	var label := ""
	for m in d.tags():
		if m.who == b:
			label = m.label
	t.check(label.contains("WARDED") and label.contains("DEATH"), "the ward shows on the runner's tag (%s)" % label)
	ClarityKit.done(s)


## A warded runner still falls to another kind, through his escort (a strike that takes his wardens too).
static func _ward_other_kind(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(a, &"doom", a.ground_pos)
	var near := false
	var waited := 0.0
	while not near and waited < 40.0:
		Tier2Kit.walk(s, 0.5)
		waited += 0.5
		near = d.escort_of(b).size() == 2 and waited >= 10.0
		for w in d.escort_of(b):
			near = near and w.ground_pos.distance_to(b.ground_pos) <= 0.5
	Tier2Kit.cast(s, "smite", b.ground_pos)
	Tier2Kit.walk(s, 2.0)
	t.check(near and d.stopped(b) and d.stars_stopped() == 2, "a warded runner falls to another kind through his escort (a Smite on all three) (%s %s %.1f)" % [near, d.stopped(b), waited])
	ClarityKit.done(s)


## A death the escort turns away (R4a) leaves no sign of its kind behind (_fell_by): the Eye then led out under a hold warns the other
## against that hold (TRANCE), not against the death that never came (review B, Important 1).
static func _spared_then_led(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	d._warn_eye(a, [&"sky"] as Array[StringName])
	var near := false
	var waited := 0.0
	while not near and waited < 40.0:
		Tier2Kit.walk(s, 0.5)
		waited += 0.5
		near = d.escort_of(a).size() == 2
		for w in d.escort_of(a):
			near = near and w.ground_pos.distance_to(a.ground_pos) <= MaskDirector.SHIELD_R - 0.2
	Tier2Kit.cast(s, "deathmark", a.ground_pos)
	Tier2Kit.walk(s, DeathMarkFx.MARK_TIME + 2.0)
	var spared := near and _alive(a) and not d.stopped(a) and (s.banners as Array).has(MaskDirector.SHIELD_BANNER)
	t.check(spared and not d.warned_eye(b), "a Death Mark on the escorted runner is turned away; the other is not warned (%s %.1f)" % [near, waited])
	var out := ClarityKit.outside_point(a.ground_pos)
	a.whisper(out, 30.0)
	Kit.arrive(a, out)
	d._last_pos[a.get_instance_id()] = out
	Tier2Kit.walk(s, 1.0)
	t.check(d.stopped(a) and d.warned_eye(b) and d.warded(b) == ([&"trance"] as Array[StringName]),
		"then led out under a whisper: the other is warded against TRANCE, not the spared DEATH (%s)" % [d.warded(b)])
	ClarityKit.done(s)


## One strike never takes both Eyes (spec 2.9, _same_breath): the second Eye struck in the very frame the first fell masked is warded first
## and spared -- two deaths in one frame, then a Doom over both.
static func _one_strike(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	var c := _corner(s)
	_alone(d, a, c)
	_alone(d, b, c + Vector2(0.3, 0.0))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(a, &"doom", a.ground_pos)
	(s.crowd as Crowd)._field.kill(b, &"doom", b.ground_pos)
	t.check(not _alive(a) and _alive(b) and d.warded(b) == ([&"death"] as Array[StringName]),
		"two deaths in one frame: the first Eye falls, the second is warded against DEATH and spared (%s)" % [d.warded(b)])
	Tier2Kit.walk(s, 1.0)
	t.check(d.stars_stopped() == 1 and not d.stopped(b) and d.warned_eye(b), "one Eye stopped, the other runs (%d)" % d.stars_stopped())
	ClarityKit.done(s)
	var s2 := _world()
	var d2 := s2.d as MaskDirector
	var a2 := d2.eyes[0]
	var b2 := d2.eyes[1]
	var c2 := _corner(s2)
	_alone(d2, a2, c2)
	_alone(d2, b2, c2 + Vector2(0.3, 0.0))
	Tier2Kit.walk(s2, 0.5)
	Tier2Kit.cast(s2, "doom", c2 + Vector2(0.15, 0.0))
	Tier2Kit.walk(s2, 2.0)
	var stopped := int(d2.stopped(a2)) + int(d2.stopped(b2))
	t.check(stopped == 1 and _alive(a2) != _alive(b2) and (s2.banners as Array).has(MaskDirector.WARD_BANNER),
		"a Doom over both Eyes takes one; the other is spared by the ward (%d stopped)" % stopped)
	ClarityKit.done(s2)


## One lift never takes both Eyes (spec 2.9, final review I1): a Skylift over both masked Eyes, setting them down past the walls, stops one; the
## other is set back where he stood, warded against VANISHING, and runs.
static func _one_lift(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	var c := _corner(s)
	_alone(d, a, c)
	_alone(d, b, c + Vector2(0.3, 0.0))
	Tier2Kit.walk(s, 0.5)
	Tier2Kit.cast(s, "skylift", c + Vector2(0.15, 0.0), {"to": ClarityKit.outside_point(c)})
	Tier2Kit.walk(s, SkyliftFx.T_TAKE + 1.5)
	var n := int(d.stopped(a)) + int(d.stopped(b))
	var other := b if d.stopped(a) else a
	t.check(n == 1 and d.stars_stopped() == 1, "a lift over both masked Eyes, set down past the walls, stops one (%d stopped)" % n)
	t.check(not Walls.outside(other.ground_pos) and not d._lifted.has(other.get_instance_id()) and other.ground_pos.distance_to(c) < 3.0
		and d.warded(other).has(&"vanishing") and d.warned_eye(other),
		"the other is set back where he stood (never latched lifted), warded against VANISHING, and runs (%s, %.2f from his place after his first steps)"
		% [d.warded(other), other.ground_pos.distance_to(c)])
	ClarityKit.done(s)


## A cast of `key` at `at` on the Rules' books (what credits a death of its kinds), without its effect.
static func _book(s: Dictionary, key: String, at: Vector2) -> void:
	var rules: Rules = s.rules
	rules._casts.append({"key": key, "fx": null, "at": at, "buildings": 0, "kills": 0, "chained": false, "until": rules._elapsed + 60.0})


## Deaths of the kinds Person.die() once never asked the hook about (pit, gone; final review I3) reach the Mask too: two pit deaths in one frame
## -- a wide pit power over both masked Eyes -- take one; the other is warded against that same power and spared, and runs. Then a real Light of
## Solaris over both Eyes stops one.
static func _one_pit(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	var c := _corner(s)
	_alone(d, a, c)
	_alone(d, b, c + Vector2(0.3, 0.0))
	Tier2Kit.walk(s, 0.5)
	t.check(a.get(&"deathless_all") == true and b.get(&"deathless_all") == true, "every suspect's hook is asked for every death kind (deathless_all)")
	_book(s, "gatebelow", c)
	(s.crowd as Crowd)._field.kill(a, &"pit", a.ground_pos)
	(s.crowd as Crowd)._field.kill(b, &"pit", b.ground_pos)
	t.check(not _alive(a) and _alive(b) and not d.warded(b).is_empty(),
		"two pit deaths in one frame: the first Eye falls, the second is warded against that power and spared (%s)" % [d.warded(b)])
	Tier2Kit.walk(s, 1.0)
	t.check(d.stars_stopped() == 1 and not d.stopped(b) and d.warned_eye(b), "one Eye stopped, the other runs (%d)" % d.stars_stopped())
	ClarityKit.done(s)
	var s2 := _world()
	var d2 := s2.d as MaskDirector
	var a2 := d2.eyes[0]
	var b2 := d2.eyes[1]
	var c2 := _corner(s2)
	_alone(d2, a2, c2)
	_alone(d2, b2, c2 + Vector2(0.3, 0.0))
	Tier2Kit.walk(s2, 0.5)
	Tier2Kit.cast(s2, "solaris", c2 + Vector2(0.15, 0.0))
	Tier2Kit.walk(s2, LightOfSolaris.T_END + LightOfSolaris.AFTER + 1.0)
	var n := int(d2.stopped(a2)) + int(d2.stopped(b2))
	t.check(n == 1 and _alive(a2) != _alive(b2), "a Light of Solaris over both Eyes takes one; the other is spared by the ward (%d stopped)" % n)
	ClarityKit.done(s2)


## The ward holds against a power with no sign kind of its own (a Tier 3+ one): an Eye taken through a door of stars (&"gone") warns the other,
## warded against that power; a later death of the same kind is spared, and his tag names no power.
static func _pit_ward(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	_book(s, "fargate", a.ground_pos)
	(s.crowd as Crowd)._field.kill(a, &"gone", a.ground_pos)
	Tier2Kit.walk(s, 1.0)
	t.check(d.stopped(a) and d.warned_eye(b) and not d.warded(b).is_empty(), "an Eye taken through a door warns the other, warded (%s)" % [d.warded(b)])
	_book(s, "fargate", b.ground_pos)
	(s.crowd as Crowd)._field.kill(b, &"gone", b.ground_pos)
	t.check(_alive(b) and not d.stopped(b) and (s.banners as Array).has(MaskDirector.WARD_BANNER), "a death of that power on him: spared (the ward)")
	var label := ""
	for m in d.tags():
		if m.who == b:
			label = m.label
	t.check(label.contains("WARDED") and not label.to_lower().contains("gate") and not label.to_lower().contains("fargate"),
		"his tag shows the ward and names no power (%s)" % label)
	ClarityKit.done(s)


## The escort's shield (R4a) turns away a pit death too: a pit power whose reach takes the escorted runner but misses a warden.
static func _pit_escort(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	_alone(d, a, _corner(s))
	Tier2Kit.walk(s, 0.5)
	d._warn_eye(a, [&"sky"] as Array[StringName])
	var near := false
	var waited := 0.0
	while not near and waited < 40.0:
		Tier2Kit.walk(s, 0.5)
		waited += 0.5
		near = d.escort_of(a).size() == 2
		for w in d.escort_of(a):
			near = near and w.ground_pos.distance_to(a.ground_pos) <= MaskDirector.SHIELD_R - 0.2
	var mid := Vector2.ZERO
	for w in d.escort_of(a):
		mid += w.ground_pos / 2.0
	var dir := (a.ground_pos - mid).normalized()
	var r := d._strike_reach({"key": "deep"})
	_book(s, "deep", a.ground_pos + dir * (r + MaskDirector.ROAM * 0.5))
	(s.crowd as Crowd)._field.kill(a, &"pit", a.ground_pos)
	t.check(near and _alive(a) and not d.stopped(a) and (s.banners as Array).has(MaskDirector.SHIELD_BANNER),
		"a pit death on the escorted runner, his wardens out of its reach, is turned away (%s %.1f)" % [near, waited])
	ClarityKit.done(s)


## Gate pairs [P, Q] on Aldermere's exit roads: P on the road inside the walls (1.2 in), Q on it outside (1.6 out), |PQ| <= 3.6.
static func _gates(s: Dictionary) -> Array:
	var crowd: Crowd = s.crowd
	var out := []
	for e: Vector2 in City.current().exits():
		var road := crowd._grid.path(e, Vector2.ZERO)
		if road.is_empty():
			continue
		var pts: Array[Vector2] = [e]
		for p in road:
			pts.append(p)
		var dense: Array[Vector2] = []
		for i in range(pts.size() - 1):
			var n := maxi(int(pts[i].distance_to(pts[i + 1]) / 0.25), 1)
			for k in n:
				dense.append(pts[i].lerp(pts[i + 1], float(k) / n))
		var first_in := -1
		for i in dense.size():
			if not Walls.outside(dense[i]):
				first_in = i
				break
		if first_in < 0:
			continue
		var at_in := Vector2.INF
		for i in range(first_in, dense.size()):
			if dense[i].distance_to(dense[first_in]) >= 1.2:
				at_in = dense[i]
				break
		var at_out := Vector2.INF
		for i in range(first_in - 1, -1, -1):
			if dense[i].distance_to(dense[first_in]) >= 1.6:
				at_out = dense[i]
				break
		if at_in != Vector2.INF and at_out != Vector2.INF and at_in.distance_to(at_out) <= 3.6 and crowd._grid.walkable(at_out):
			out.append([at_in, at_out])
	return out


## The compelled-Eye probe (Ruling V4.14), level 1: Eye A stood at a gate and an ENTHRALL cast past it leads him out -- stopped, and Eye B is
## warded against the compulsion; B, caught at another gate before his escort comes, is shaken off and walked back. Not won.
static func _enthrall_before_escort(t) -> void:
	var s := _world(0, 1)
	var d := s.d as MaskDirector
	var gates := _gates(s)
	var a := d.eyes[0]
	var b := d.eyes[1]
	t.check(gates.size() >= 2, "two gate roads (%d)" % gates.size())
	_alone(d, a, gates[0][0])
	Tier2Kit.walk(s, 0.5)
	Tier2Kit.cast(s, "wisp", gates[0][1], {"mode": "enthrall"})
	var w := 0.0
	while not d.stopped(a) and w < 20.0:
		Tier2Kit.walk(s, 0.25)
		w += 0.25
	t.check(d.stopped(a) and d.warned_eye(b) and d.warded(b).has(MaskDirector.COMPELLED_WARD),
		"an Eye enthralled past the walls is stopped; the other is warded against the compulsion (%s)" % [d.warded(b)])
	_alone(d, b, gates[1][0])
	Tier2Kit.walk(s, 0.25)
	Tier2Kit.cast(s, "wisp", gates[1][1], {"mode": "enthrall"})
	var held := false
	w = 0.0
	while w < 25.0 and not d.stopped(b):
		Tier2Kit.walk(s, 0.25)
		w += 0.25
		held = held or b.mind == Person.Mind.COMPELLED
	var r: Rules = s.rules
	t.check(not d.stopped(b) and not Walls.outside(b.ground_pos) and d.stars_stopped() == 1 and not r.won,
		"the warded Eye caught before his escort comes is shaken off, never led out: not won (held once %s, stars %d, won %s)" % [held, d.stars_stopped(), r.won])
	ClarityKit.done(s)


## The compelled-Eye probe, level 5 (Procession): one light cast on Eye A's group and drifted out of the nearest gate takes Eye B on its way
## (layout 2): one Eye is stopped, the other is shaken off and walked back, both in the same breath. Not won.
static func _enthrall_pair(t) -> void:
	var s := _world(2)
	var d := s.d as MaskDirector
	var a := d.eyes[0]
	var b := d.eyes[1]
	var best := []
	for g in _gates(s):
		if best.is_empty() or (g[0] as Vector2).distance_to(a.ground_pos) < (best[0] as Vector2).distance_to(a.ground_pos):
			best = g
	Tier2Kit.walk(s, 1.0)
	(s.rules as Rules).levels["wisp"] = 5
	var fx := Tier2Kit.cast(s, "wisp", a.ground_pos, {"mode": "enthrall"}) as WillOWisp
	fx.follow_up(best[0], {})
	var w := 0.0
	var phase := 0
	var both := false
	while w < fx.duration + 1.0:
		Tier2Kit.walk(s, 0.25)
		w += 0.25
		both = both or (a.mind == Person.Mind.COMPELLED and b.mind == Person.Mind.COMPELLED)
		if phase == 0 and fx.light_at.distance_to(best[0]) < 0.1:
			fx.follow_up(best[1], {})
			phase = 1
	Tier2Kit.walk(s, 1.0)
	var r: Rules = s.rules
	t.check(both and d.stars_stopped() == 1 and not r.won, "one light led out over both Eyes stops one only: not won (both held %s, stars %d, won %s %s)"
		% [both, d.stars_stopped(), r.won, r.over_reason])
	ClarityKit.done(s)


## The pre-cast words: a kill or a lift whose reach holds a masked suspect says HE MAY BE INNOCENT, for an Eye and an innocent alike.
static func _may_be_innocent(t) -> void:
	var s := _world()
	var d := s.d as MaskDirector
	var eye := d.eyes[0]
	var timid := _of(d, d.group_of(eye), MaskLedger.Role.TIMID)
	var a := d.why_not("doom", eye.ground_pos)
	var b := d.why_not("doom", timid.ground_pos)
	var c := d.why_not("skylift", timid.ground_pos)
	var e := d.why_not("deathmark", eye.ground_pos)
	t.check(a == MaskDirector.MAY_BE_INNOCENT and a == b and c == a and e == a, "why_not HE MAY BE INNOCENT is the same for an Eye and an innocent (%s|%s|%s|%s)" % [a, b, c, e])
	ClarityKit.done(s)


## WARN_NEEDS_SIGHT (R-T1): an innocent's death no Eye's group sees costs the minute only.
static func _unseen_innocent(t) -> void:
	t.check(MaskDirector.WARN_NEEDS_SIGHT, "WARN_NEEDS_SIGHT is on (R-T1)")
	var s := _world()
	var d := s.d as MaskDirector
	var inn := _of(d, 2, MaskLedger.Role.TIMID)
	_alone(d, inn, _corner(s))
	Tier2Kit.walk(s, 0.5)
	(s.crowd as Crowd)._field.kill(inn, &"doom", inn.ground_pos)
	Tier2Kit.walk(s, 2.5)
	t.check(not d.warned() and d.innocents_killed() == 1 and is_equal_approx(d.leave_at(), MaskDirector.LEAVE_AT - MaskDirector.LEAVE_STEP)
		and not (s.banners as Array).has(MaskDirector.INNOCENT_BANNER), "WARN_NEEDS_SIGHT=true: an unseen innocent's death costs only the minute")
	ClarityKit.done(s)


## SignTests.test_of is MaskDirector's old classifier: the director delegates (R20, R21 included).
static func _sign_tests(t) -> void:
	t.check(SignTests.test_of({"kind": &"vanishing", "key": "skylift", "victims": []}, null) == &"wonder"
		and SignTests.test_of({"kind": &"wall", "key": "noleave", "victims": []}, null) == &"fear"
		and SignTests.test_of({"kind": &"death", "key": "breath", "victims": []}, null) == &""
		and SignTests.test_of({"kind": &"sky", "key": "smite", "victims": []}, null) == &"fear"
		and SignTests.test_of({"kind": &"fire", "key": "ember", "victims": []}, null) == &"wonder"
		and SignTests.test_of({"kind": &"", "key": "", "victims": []}, null) == &"", "SignTests.test_of: wonders, fears, Breath's air none (R20, R21)")
	var d := MaskDirector.new()
	t.check(d.test_of({"kind": &"wall", "key": "noleave", "victims": []}) == &"fear", "MaskDirector.test_of delegates")
