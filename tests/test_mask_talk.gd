extends RefCounted
## The Mask's answer to Mission Talk: first that no word can tell a spy from an honest man, then which moments are true and when, who holds each
## role, and that the answer only reads. The world is test_mask.gd's.

const Mask := preload("res://tests/test_mask.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const MOMENTS: Array[StringName] = [&"chat", &"startled", &"tested", &"cleared", &"one_gone", &"walk", &"running"]
const ROLES: Array[StringName] = [&"suspect", &"honest", &"stranger", &"eye", &"warden", &"witness"]


static func run(t) -> void:
	_secret(t)
	_secret_two_nights(t)
	_lists(t)
	_start(t)
	_eye(t)
	_strangers(t)
	_tested(t)
	_one_gone(t)
	_walk(t)
	_running(t)
	_report(t)
	_report_of_runners(t)
	_holders(t)
	_run_holders(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: MaskDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: MaskDirector, moment: StringName, eye := Vector2.INF) -> bool:
	return _cast(d, eye).now.get(moment, false)


static func _got(d: MaskDirector, role: StringName, eye := Vector2.INF) -> Array:
	return _cast(d, eye).people.get(role, [])


static func _world(eye_plan := 0, role_plan := 0) -> Dictionary:
	var s := Mask._world(0, eye_plan, role_plan)
	Tier2Kit.walk(s, 0.6)
	return s


## Everyone the director keeps, always in the same order.
static func _everyone(d: MaskDirector) -> Array:
	var out: Array = d.suspects.duplicate()
	out.append_array(d.all_keepers())
	out.append_array(d.all_onlookers())
	return out


## A cast as text, people as their places in _everyone() (-1: somebody else), so that two nights can be compared.
static func _shape(d: MaskDirector, c: TalkCast) -> String:
	var all := _everyone(d)
	var people := {}
	for role: StringName in c.people:
		people[role] = (c.people[role] as Array).map(func(p: Variant) -> int: return all.find(p))
	return str([c.now, people, c.voices, c.places, c.near])


static func _shapes(d: MaskDirector) -> Array:
	var out := [_shape(d, _cast(d))]
	for g in 4:
		out.append(_shape(d, _cast(d, d.stop_point(g))))
	return out


## Makes the suspects `roles` says (by place in d.suspects) who they are, as setup and the signs seen would have: the plans (-1: none fits),
## the Eyes, the ledger's roles and what each reacted with. What everybody saw (cleared, tested, where all stand) stays.
static func _recast(d: MaskDirector, roles: Array, eye_plan := -1, role_plan := -1) -> void:
	d.eye_plan = eye_plan
	d.role_plan = role_plan
	d.eyes.clear()
	d._eye_ids.clear()
	for i in d.suspects.size():
		var p := d.suspects[i] as Person
		var id := p.get_instance_id()
		d._role[id] = roles[i]
		d.ledger._roles[id] = roles[i]
		if roles[i] == MaskLedger.Role.EYE:
			d.eyes.append(p)
			d._eye_ids[id] = true
		if d._last.has(id):
			var test := 0 if d.ledger.tested(d.group_of(p), &"fear") else 1
			d._last[id] = MaskLedger.REACT[roles[i]][test]
			if d._moves.has(id):
				d._moves[id].r = d._last[id]


## The role of each suspect under `eye_plan` and `role_plan` (as _begin() gives them out).
static func _roles(d: MaskDirector, eye_plan: int, role_plan: int) -> Array:
	var out := []
	for i in d.suspects.size():
		var p := d.suspects[i] as Person
		var g := d.group_of(p)
		var slot := int(MaskDirector.ROLE_PLANS[role_plan][(int(d._slot_of[p.get_instance_id()]) + g) % 3])
		var eye: bool = MaskDirector.EYE_PLANS[eye_plan].has(g)
		out.append([MaskLedger.Role.TIMID, MaskLedger.Role.ALOOF, MaskLedger.Role.EYE if eye else MaskLedger.Role.PLAIN][slot])
	return out


## Every plan of Eyes and characters, and every single swap of an Eye and an innocent: the cast is the same.
static func _same_for_all(t, d: MaskDirector, state: String) -> void:
	var real := _roles(d, d.eye_plan, d.role_plan)
	var kept := [d.eye_plan, d.role_plan, d._last.duplicate(), d._moves.duplicate(true)]
	var want := _shapes(d)
	var bad := 0
	for e in MaskDirector.EYE_PLANS.size():
		for r in MaskDirector.ROLE_PLANS.size():
			_recast(d, _roles(d, e, r), e, r)
			bad += 1 if _shapes(d) != want else 0
	for i in real.size():
		for k in real.size():
			if real[i] == MaskLedger.Role.EYE and real[k] != MaskLedger.Role.EYE:
				var swapped := real.duplicate()
				swapped[i] = real[k]
				swapped[k] = real[i]
				_recast(d, swapped)
				bad += 1 if _shapes(d) != want else 0
	_recast(d, real, kept[0], kept[1])
	d._last = kept[2]
	d._moves = kept[3]
	t.check(bad == 0, "%s: an Eye and an innocent may change places and the talk is the same (%d differ)" % [state, bad])


static func _cleared_of(d: MaskDirector, g: int) -> int:
	return (d.groups[g] as Array).filter(func(p: Variant) -> bool: return Mask._alive(p) and d.ledger.cleared(p)).size()


static func _secret(t) -> void:
	var s := _world(0, 0)
	var d := Mask._d(s)
	t.check(d.eyes.size() == 2 and _roles(d, d.eye_plan, d.role_plan) == d.suspects.map(func(p: Variant) -> int:
		return d._role[(p as Person).get_instance_id()]), "the test's roles are the director's (precondition)")
	_same_for_all(t, d, "the first chats")
	# Real signs on the two groups that hide an Eye: a body before one (stare, pass), a wall round the other (temple, home).
	Tier2Kit.cast(s, "doom", Mask._keeper(d, 0).ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(d._phase[0] == &"react" and _cleared_of(d, 0) == 1 and not d._moves.is_empty(), "a body: one of the group cleared, the others moving (precondition)")
	_same_for_all(t, d, "reacting to a body")
	Tier2Kit.cast(s, "noleave", d.stop_point(1))
	Tier2Kit.walk(s, 3.0)
	t.check(d._phase[1] == &"react" and _cleared_of(d, 1) == 1 and d._last.values().has(&"temple")
		and d.eyes.all(func(p: Person) -> bool: return d.masked(p)), "a wall: one cleared, one runs for the Temple, nobody unmasked (precondition)")
	_same_for_all(t, d, "reacting to a wall")
	Mask._until_chat(s, 0)
	_same_for_all(t, d, "a chat of a tested group")
	(d.suspects[4] as Person).inside = true
	_same_for_all(t, d, "one gone")
	d._leave()
	Tier2Kit.walk(s, 12.0)
	_same_for_all(t, d, "the walk-out")
	ClarityKit.done(s)


## Two nights that differ only in who the Eyes are, walked side by side: the same words, people and places until somebody is at the Temple.
static func _secret_two_nights(t) -> void:
	var seen: Array = []
	for plan: Array in [[0, 0], [5, 3]]:
		var s := _world(plan[0], plan[1])
		var d := Mask._d(s)
		var night := []
		for step in 8:
			Tier2Kit.walk(s, 5.0)
			night.append(_shapes(d))
		d._leave()
		for step in 4:
			Tier2Kit.walk(s, 5.0)
			night.append(_shapes(d))
		seen.append(night)
		ClarityKit.done(s)
	t.check(seen[0] == seen[1], "two nights with other Eyes sound alike")


static func _lists(t) -> void:
	t.check(MaskDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(MaskDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	t.check(MaskDirector.new().talk_rows() == MaskScenes.ROWS, "its words are MaskScenes'")


static func _start(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	var c := _cast(d)
	t.check(c.now.keys() == [&"chat"], "at the start: the groups chat and nothing else (%s)" % [c.now.keys()])
	t.check(c.people.keys() == [&"suspect", &"stranger"] and c.voices.is_empty() and c.places.is_empty(),
		"suspects and strangers, no voice, no danger (%s)" % [c.people.keys()])
	t.check(c.near == {&"witness": d.lantern_door()}, "a witness is sought at the Temple's door")
	t.check(_got(d, &"suspect").size() == 3 and _same(_got(d, &"stranger"), _at_chats(d)), "one group's three, the strangers where a group chats")
	ClarityKit.done(s)


static func _eye(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	for g in 4:
		if not d.chatting(g):
			continue
		var got := _got(d, &"suspect", d.stop_point(g))
		t.check(got.size() == 3 and got.all(func(p: Person) -> bool: return d.group_of(p) == g), "the chatting group nearest the eye (%d)" % g)
	for g in 4:
		d._phase[g] = &"walk"
	t.check(not _is(d, &"chat") and _got(d, &"suspect").is_empty(), "nobody chats: no chat, no suspects")
	ClarityKit.done(s)


## The keepers and onlookers of the stop of every group that chats.
static func _at_chats(d: MaskDirector) -> Array:
	var out := []
	for g in 4:
		if d.chatting(g):
			out.append_array([d.keeper_of(g, d.stop_of(g)), d.onlooker_of(g, d.stop_of(g))])
	return out


static func _same(got: Array, want: Array) -> bool:
	return got.size() == want.size() and want.all(got.has)


static func _strangers(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	t.check(d.chatting(0) and d.chatting(1) and not d.chatting(3), "two groups chat, one walks (precondition)")
	var got := _got(d, &"stranger")
	t.check(_same(got, _at_chats(d)), "strangers: of the stops where a group chats (%d)" % got.size())
	t.check(not got.has(d.keeper_of(0, 1 - d.stop_of(0))), "nobody of a stop left empty")
	t.check(not got.has(d.keeper_of(3, 0)) and not got.has(d.onlooker_of(3, 1)), "nobody of a group that walks")
	d._phase[0] = &"react"
	var c := _cast(d)
	t.check(c.now.get(&"startled", false) and not c.now.get(&"chat", false) and d.chatting(1), "one reacts beside one chatting: no chat")
	t.check(_same(c.people[&"stranger"], [d.keeper_of(0, 0), d.keeper_of(0, 1), d.onlooker_of(0, 0), d.onlooker_of(0, 1)]),
		"and the strangers are the reacting group's")
	for g in 4:
		d._phase[g] = &"walk"
	t.check(_got(d, &"stranger").size() == 16 and not _is(d, &"chat"), "nobody chats or reacts: every stranger, no chat")
	ClarityKit.done(s)


static func _tested(t) -> void:
	var s := _world(3)  # group 0 hides no Eye, and chats at its slots from the start
	var d := Mask._d(s)
	var g := 0
	var at := d.stop_point(g)
	t.check(not _is(d, &"startled", at) and not _is(d, &"tested", at) and not _is(d, &"cleared", at), "before any sign: none of it")
	Tier2Kit.cast(s, "doom", Mask._keeper(d, g).ground_pos)
	Tier2Kit.walk(s, 3.0)
	t.check(d.groups[g].size() == 3 and d.groups[g].all(Mask._alive), "the keeper alone is dead (precondition)")
	var mine := [d.keeper_of(g, 0), d.keeper_of(g, 1), d.onlooker_of(g, 0), d.onlooker_of(g, 1)].filter(Mask._alive)
	t.check(_is(d, &"startled") and mine.size() == 3 and _got(d, &"stranger").size() == 3 and mine.all(_got(d, &"stranger").has),
		"a group reacts: its own keepers and onlookers are the strangers (%d)" % _got(d, &"stranger").size())
	t.check(_got(d, &"suspect", at).all(func(p: Person) -> bool: return d.group_of(p) != g), "a reacting group does not chat")
	Mask._until_chat(s, g, 5.0)
	var c := _cast(d, d.stop_point(g))
	t.check(not c.now.get(&"startled", false) and c.now.get(&"tested", false) and c.now.get(&"cleared", false), "after: tested and cleared")
	var honest: Array = c.people.get(&"honest", [])
	t.check(honest.size() == 2 and honest.all(func(p: Person) -> bool: return d.ledger.cleared(p))
		and (c.people[&"suspect"] as Array).size() == 1 and not honest.has(c.people[&"suspect"][0]), "the cleared are honest, not suspects")
	var other := (g + 1) % 4
	Mask._until_chat(s, other, 5.0)
	t.check(not _is(d, &"tested", d.stop_point(other)) and _is(d, &"cleared", d.stop_point(other)),
		"by another group nothing was tested; a cleared one is still there")
	ClarityKit.done(s)


static func _one_gone(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	t.check(not _is(d, &"one_gone"), "all twelve there")
	var p := d.suspects[0] as Person
	var at := p.ground_pos
	p.inside = true
	t.check(_is(d, &"one_gone"), "one indoors: gone")
	p.inside = false
	Kit.arrive(p, ClarityKit.outside_point(at))
	t.check(_is(d, &"one_gone"), "one past the walls: gone")
	Kit.arrive(p, at)
	t.check(not _is(d, &"one_gone"), "back")
	Kit.free_body(s, p)
	t.check(_is(d, &"one_gone") and _got(d, &"suspect", at).size() == 2 and _got(d, &"suspect", at).all(Mask._alive), "freed: gone")
	d._leave()
	t.check(not _is(d, &"one_gone"), "not once they walk")
	ClarityKit.done(s)


static func _walk(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	t.check(not _is(d, &"walk"), "no walk yet")
	d._phase[0] = &"react"
	d._leave()
	Tier2Kit.walk(s, 3.0)
	var c := _cast(d)
	t.check(c.now.get(&"walk", false) and not c.now.get(&"chat", false) and not c.now.get(&"startled", false), "the walk-out: walk only")
	t.check((c.people[&"suspect"] as Array).size() == 12 and (c.people[&"stranger"] as Array).size() == 16,
		"all of them on the way, whatever the group was doing")
	for v: Variant in d.suspects:
		(v as Person).inside = true
	t.check(not _is(d, &"walk") and _got(d, &"suspect").is_empty(), "all inside: nobody walks")
	ClarityKit.done(s)


static func _running(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	t.check(not _is(d, &"running") and _got(d, &"eye").is_empty() and _got(d, &"warden").is_empty(), "no Eye runs")
	Mask._escorted(s)
	var c := _cast(d)
	t.check(c.now.get(&"running", false) and (c.people[&"eye"] as Array).size() == 2, "both run")
	var wardens: Array = c.people.get(&"warden", [])
	t.check(wardens.size() == 4 and d.eyes.all(func(e: Person) -> bool:
		return d.escort_of(e).all(func(w: Person) -> bool: return wardens.has(w))), "their escorts are the wardens")
	t.check(d.eyes.all(func(e: Person) -> bool: return not _got(d, &"suspect").has(e)), "a running Eye is no suspect")
	Kit.free_body(s, wardens[0])
	t.check(_got(d, &"warden").size() == 3, "a freed warden says nothing")
	Kit.free_body(s, d.eyes[0])
	t.check(_got(d, &"eye").size() == 1, "nor a freed Eye")
	ClarityKit.done(s)


static func _report(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	var eye := d.eyes[0]
	Mask._unmask(d, eye)
	t.check(_got(d, &"eye").is_empty() and not _got(d, &"suspect", d.stop_point(d.group_of(eye))).has(eye),
		"an unmasked Eye who does not run holds no role")
	d._leave()
	Kit.arrive(eye, d.lantern_door())
	d._last_pos[eye.get_instance_id()] = eye.ground_pos
	Tier2Kit.walk(s, 0.5)
	t.check(d._filed and _got(d, &"eye") == [eye], "the report: the Eye at the door (%d)" % _got(d, &"eye").size())
	var talk := MissionTalk.new()
	t.check(talk._able(eye), "who can speak the last line himself")
	talk.free()
	ClarityKit.done(s)


## With both Eyes running, the report is the one's who reached the door.
static func _report_of_runners(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	Mask._escorted(s)
	var eye := d.eyes[0]
	t.check(_got(d, &"eye").size() == 2, "both run (precondition)")
	d._arrive(eye, d.lantern_door())
	t.check(d._filed and _got(d, &"eye") == [eye] and d.warned_eye(d.eyes[1]), "the report filed: only he who reached the door")
	ClarityKit.done(s)


## A warden and a running Eye who go indoors or die hold their role no longer (the wardens first: they shield the Eye).
static func _run_holders(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	Mask._escorted(s)
	for role: StringName in [&"warden", &"eye"]:
		var held := _got(d, role)
		var p := held[0] as Person
		p.inside = true
		t.check(not _got(d, role).has(p), "%s: not indoors" % role)
		p.inside = false
		t.check(_got(d, role).has(p), "%s: back" % role)
		if role == &"eye":
			for w in d.escort_of(p):
				(s.crowd as Crowd)._field.kill(w, &"fire")
		(s.crowd as Crowd)._field.kill(p, &"fire")
		t.check(not p.is_alive() and not _got(d, role).has(p), "%s: not dead" % role)
	ClarityKit.done(s)


## Each role's holder who dies, goes indoors, leaves the walls or is freed holds it no longer.
static func _holders(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	d.ledger._cleared[(d.suspects[0] as Person).get_instance_id()] = true
	var at := d.stop_point(0)
	for role: StringName in [&"suspect", &"honest", &"stranger"]:
		var held := _got(d, role, at)
		t.check(not held.is_empty(), "somebody is %s" % role)
		var p := held[0] as Person
		var stand := p.ground_pos
		p.inside = true
		t.check(not _got(d, role, at).has(p), "%s: not indoors" % role)
		p.inside = false
		Kit.arrive(p, ClarityKit.outside_point(stand))
		t.check(not _got(d, role, at).has(p), "%s: not past the walls" % role)
		Kit.arrive(p, stand)
		t.check(_got(d, role, at).has(p), "%s: back" % role)
		(s.crowd as Crowd)._field.kill(p, &"fire")
		t.check(not _got(d, role, at).has(p), "%s: not dead" % role)
		var count := _got(d, role, at).size()
		Kit.free_body(s, p)
		t.check(_got(d, role, at).size() == count, "%s: not freed" % role)
	ClarityKit.done(s)


## Everything the director holds that a read could change, as text.
static func _private(d: MaskDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and name.begins_with("_"):
			out[name] = str(d.get(name))
	return out


static func _read_only(t) -> void:
	var s := _world()
	var d := Mask._d(s)
	Mask._escorted(s)
	d.ledger._cleared[(d.suspects[0] as Person).get_instance_id()] = true
	var vars := _private(d)
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	var ledger := str([d.ledger._cleared, d.ledger._done, d.ledger._kinds, d.groups, d.suspects, d.eyes])
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its tags")
	t.check(ClarityKit.snapshot(s) == before and str([d.ledger._cleared, d.ledger._done, d.ledger._kinds, d.groups, d.suspects, d.eyes]) == ledger,
		"nor the world or the ledger")
	ClarityKit.done(s)
