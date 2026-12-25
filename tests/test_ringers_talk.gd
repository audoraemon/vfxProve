extends RefCounted
## The Bell-Ringers' answer to Mission Talk: who is who (BellRingersDirector.talk_cast()), which moments are true and when, and that the answer
## only reads. The world and its helpers are test_bell_ringers.gd's, with a Herald Lantern where the bell matters.

const Ringers := preload("res://tests/test_bell_ringers.gd")
const Herald := preload("res://tests/test_herald.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Warning := preload("res://tests/test_warning_talk.gd")

const MOMENTS: Array[StringName] = [&"waiting", &"set_out", &"run", &"alone", &"relay", &"queue", &"climb", &"called", &"keeper", &"tolled",
	&"herald", &"one_stopped", &"two_stopped"]
const ROLES: Array[StringName] = [&"post", &"ringer", &"mate", &"keeper", &"herald", &"offduty", &"witness"]


static func run(t) -> void:
	_lists(t)
	_waiting(t)
	_out(t)
	_alone_and_relay(t)
	_rope(t)
	_keeper(t)
	_tolled(t)
	_stopped(t)
	_read_only(t)
	Person.frame_no = -1


static func _night() -> Dictionary:
	var s := Ringers._world()
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_HERALD)
	(s.rules as Rules).lantern = lw
	return s


static func _crew(r: RingerDirector) -> Array:
	var out: Array = [r.messenger]
	out.append_array(r.mates)
	return out


static func _lists(t) -> void:
	t.check(BellRingersDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(BellRingersDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	t.check(BellRingersDirector.new().talk_rows() == RingersScenes.ROWS, "The Bell-Ringers has its words")


static func _waiting(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var c := Warning._cast(d)
	t.check(c.now.get(&"waiting", false) and c.voices.get(&"post") == d.doors[0] and not c.people.has(&"ringer"), "three posts wait behind their doors")
	t.check(c.places.size() == 4 and c.places.has(d.doors[2]) and c.places.has(bell.foot), "danger near the doors and the bell's foot")
	t.check(c.near.get(&"witness") == d.lantern_door() and c.near.get(&"bystander") == d.doors[0], "a witness at the Temple, bystanders by a post")
	t.check(c.now.get(&"keeper", false) and Warning._holds(d, &"keeper", [d.ringers[0].own_keeper]), "the keeper stands, not called")
	var seen := TalkCast.new()
	seen.eye = d.doors[2]
	d.talk_cast(seen)
	t.check(seen.voices.get(&"post") == d.doors[2] and seen.near.get(&"bystander") == d.doors[2], "the post nearest the eye speaks")
	for i in 3:
		d._send(i)
	c = Warning._cast(d)
	t.check(not c.now.get(&"waiting", false) and not c.voices.has(&"post") and not c.places.has(d.doors[0]), "nobody waits once all are sent")
	Kit.done(s)


static func _out(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var r := d.ringers[0]
	t.check(not Warning._is(d, &"set_out") and Warning._holds(d, &"mate", []), "nobody at a door before the post sends")
	d._send(0)
	t.check(Warning._is(d, &"set_out") and Warning._holds(d, &"ringer", [r.messenger]) and Warning._holds(d, &"mate", r.mates), "at the door")
	t.check(not Warning._is(d, &"run") and Warning._is(d, &"waiting"), "not running yet, two posts wait")
	r.phase = WarningDirector.Phase.RUN
	var c := Warning._cast(d)
	t.check(c.now.get(&"run", false) and not c.now.get(&"set_out", false) and Warning._holds(d, &"ringer", [r.messenger])
		and Warning._holds(d, &"mate", r.mates), "he runs, his mates with him")
	t.check(c.near.get(&"bystander") == r.messenger.ground_pos, "those who watch him run are sought by him")
	d._send(1)
	var o := d.ringers[1]
	t.check(Warning._is(d, &"set_out") and not Warning._is(d, &"run") and Warning._holds(d, &"ringer", [o.messenger])
		and Warning._holds(d, &"mate", o.mates), "a crew at its door takes the words")
	o.phase = WarningDirector.Phase.RUN
	t.check(Warning._holds(d, &"ringer", [r.messenger, o.messenger]), "two crews run")
	var man := r.messenger
	var one: Person = r.mates[0]
	man.inside = true
	one.inside = true
	t.check(Warning._holds(d, &"ringer", [o.messenger]) and not (Warning._cast(d).people.get(&"mate", []) as Array).has(one), "indoors, they say nothing")
	man.inside = false
	one.inside = false
	var at := man.ground_pos
	man.ground_pos = Vector2(0.0, 40.0)
	t.check(Warning._holds(d, &"ringer", [o.messenger]), "nor outside the walls")
	man.ground_pos = at
	(s.crowd as Crowd)._field.kill(one, &"fire")
	t.check(not (Warning._cast(d).people.get(&"mate", []) as Array).has(one), "nor dead")
	Kit.free_body(s, one)
	Kit.free_body(s, man)
	t.check(Warning._holds(d, &"ringer", [o.messenger]) and Warning._is(d, &"run"), "freed ones are skipped")
	Kit.done(s)


static func _alone_and_relay(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var r := d.ringers[0]
	var o := d.ringers[1]
	d._send(0)
	d._send(1)
	r.phase = WarningDirector.Phase.RUN
	o.phase = WarningDirector.Phase.RUN
	for v: Variant in r.mates:
		(v as Person).ground_pos = r.messenger.ground_pos + Vector2(6.0, 0.0)
	var c := Warning._cast(d)
	t.check(c.now.get(&"alone", false) and not c.now.get(&"run", false) and Warning._holds(d, &"ringer", [r.messenger]), "one ringer is alone")
	for v: Variant in r.mates:
		(v as Person).ground_pos = r.messenger.ground_pos + Vector2(0.5, 0.0)
	t.check(Warning._is(d, &"run") and not Warning._is(d, &"alone"), "his mates catch up")
	var man := r.messenger
	var mate: Person = r.mates[0]
	Ringers._clear_round(s, man, [mate])
	Kit.arrive(mate, man.ground_pos + Vector2(1.0, 0.0))
	(s.crowd as Crowd)._field.kill(man, &"doom")
	Kit.run_for(s, 0.3)
	t.check(r.relays == 1 and r.messenger != man, "a seen death passes it on")
	r.phase = WarningDirector.Phase.RUN
	c = Warning._cast(d)
	t.check(c.now.get(&"relay", false) and not c.now.get(&"run", false) and not c.now.get(&"alone", false)
		and Warning._holds(d, &"ringer", [r.messenger]), "a relay, and the other ringer keeps quiet")
	r.messenger.inside = true
	t.check(not Warning._is(d, &"relay") and Warning._is(d, &"run") and Warning._holds(d, &"ringer", [o.messenger]), "the relay gone in")
	Kit.done(s)


static func _rope(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var r := d.ringers[0]
	var o := d.ringers[1]
	d._send(0)
	d._send(1)
	r.phase = WarningDirector.Phase.RUN
	o.phase = WarningDirector.Phase.RUN
	t.check(not Warning._is(d, &"queue") and not Warning._is(d, &"climb"), "the rope is free")
	Ringers._climb(r, bell)
	t.check(bell.state == BellNetwork.State.CLIMBING and bell.keeper == r.messenger, "the ringer climbs (the test's own world)")
	var c := Warning._cast(d)
	t.check(c.now.get(&"climb", false) and Warning._holds(d, &"mate", r.mates) and Warning._holds(d, &"ringer", []), "his mates watch him climb")
	t.check(not c.now.get(&"run", false) and c.near.get(&"bystander") == bell.foot, "no runner's words beside a climb; bystanders at the foot")
	Ringers._at_foot(o, bell)
	c = Warning._cast(d)
	t.check(c.now.get(&"queue", false) and c.now.get(&"climb", false) and Warning._holds(d, &"ringer", [o.messenger]) and Warning._holds(d, &"mate", r.mates),
		"a second waits at the foot")
	r.messenger.inside = true
	t.check(Warning._is(d, &"climb"), "the climb goes on wherever he is seen from")
	r.messenger.inside = false
	bell.replace_keeper(r.own_keeper)
	bell.state = BellNetwork.State.IDLE
	r.phase = WarningDirector.Phase.RUN
	t.check(not Warning._is(d, &"climb") and not Warning._is(d, &"queue"), "off the rope")
	Kit.done(s)


static func _keeper(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var keeper: Person = bell.keeper
	t.check(Warning._is(d, &"keeper") and not Warning._is(d, &"called"), "not called")
	bell.call_keeper()
	t.check(Warning._is(d, &"called") and not Warning._is(d, &"keeper") and Warning._holds(d, &"keeper", [keeper]), "called to his bell")
	keeper.inside = true
	t.check(Warning._holds(d, &"keeper", []) and not Warning._is(d, &"called"), "indoors, he says nothing")
	keeper.inside = false
	d._send(0)
	d.ringers[0].messenger = keeper
	t.check(Warning._holds(d, &"keeper", []), "a keeper who carries the warning is a ringer, not the keeper")
	d.ringers[0].messenger = d.ringers[0].watchman
	Kit.free_body(s, keeper)
	t.check(Warning._holds(d, &"keeper", []) and not Warning._is(d, &"keeper"), "a freed keeper is skipped")
	Kit.done(s)


static func _tolled(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var r := d.ringers[0]
	d._send(0)
	r.phase = WarningDirector.Phase.RUN
	Ringers._climb(r, bell)
	t.check(not Warning._is(d, &"tolled") and not Warning._is(d, &"herald") and Warning._holds(d, &"herald", []), "not rung yet")
	Herald._ring(s)
	Kit.run_for(s, 0.3)
	var c := Warning._cast(d)
	t.check(c.now.get(&"tolled", false) and c.now.get(&"herald", false) and Warning._holds(d, &"herald", [r.messenger]), "he rang it: a Herald")
	t.check(not c.now.get(&"climb", false) and not c.now.get(&"run", false) and Warning._holds(d, &"ringer", []) and Warning._holds(d, &"mate", r.mates),
		"after the toll only the mates are left")
	t.check(not c.now.get(&"keeper", false) and Warning._holds(d, &"keeper", []), "no keeper's words")
	t.check(d.ringers[1].waiting and not c.now.get(&"waiting", false) and not c.voices.has(&"post"), "the posts still waiting keep quiet")
	d._send(1)
	t.check(not Warning._is(d, &"set_out") and Warning._holds(d, &"ringer", []), "a crew sent after the toll does not speak of ringing")
	r.messenger.inside = true
	t.check(Warning._holds(d, &"herald", []), "a Herald indoors says nothing")
	Kit.done(s)


static func _stopped(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var r := d.ringers[0]
	t.check(not Warning._is(d, &"one_stopped") and Warning._holds(d, &"offduty", []), "none stopped")
	d._send(0)
	var mates := r.mates.duplicate()
	Ringers._stop(s, r)
	t.check(r.warning_dead and Warning._is(d, &"one_stopped") and not Warning._is(d, &"two_stopped"), "one stopped")
	t.check(Warning._holds(d, &"offduty", mates) and Warning._holds(d, &"mate", []), "his mates are off duty")
	(mates[0] as Person).inside = true
	t.check(Warning._holds(d, &"offduty", [mates[1]]), "one indoors says nothing")
	Kit.free_body(s, mates[0])
	t.check(Warning._holds(d, &"offduty", [mates[1]]), "nor freed")
	d._send(1)
	Ringers._stop(s, d.ringers[1])
	t.check(Warning._is(d, &"two_stopped"), "two stopped, one waits")
	d._send(2)
	t.check(not Warning._is(d, &"one_stopped") and not Warning._is(d, &"two_stopped"), "no post waits any more")
	Kit.done(s)


static func _read_only(t) -> void:
	var s := _night()
	var d: BellRingersDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	d._send(0)
	d._send(1)
	d.ringers[0].phase = WarningDirector.Phase.RUN
	Ringers._climb(d.ringers[0], bell)
	d.ringers[1].phase = WarningDirector.Phase.RUN
	var all: Array = [d]
	all.append_array(d.ringers)
	var before := _state(all)
	var world := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(before.size() > 100 and _state(all) == before, "200 asks change no variable of the director or its warnings")
	t.check(ClarityKit.snapshot(s) == world, "nor the world")
	Kit.done(s)


## Every script variable of `all`, as text.
static func _state(all: Array) -> Array:
	var out: Array = []
	for one: Object in all:
		for p: Dictionary in one.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out.append(str(one.get(String(p.name))))
	return out
