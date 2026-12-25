extends RefCounted
## Silence the witness's answer to Mission Talk (SilenceWitnessDirector.talk_cast()): who is who, which moments are true and when, and that it only
## reads. The world and its helpers are test_silence_witness.gd's.

const Silence := preload("res://tests/test_silence_witness.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Warning := preload("res://tests/test_warning_talk.gd")
const Ringers := preload("res://tests/test_ringers_talk.gd")

const MOMENTS: Array[StringName] = [&"waiting", &"set_out", &"walk", &"near", &"relay", &"one_stopped", &"three_stopped", &"tolled"]
const ROLES: Array[StringName] = [&"home", &"teller", &"mate", &"runner", &"offduty", &"witness"]


static func run(t) -> void:
	_lists(t)
	_waiting(t)
	_walk(t)
	_relay(t)
	_stopped(t)
	_read_only(t)
	Person.frame_no = -1


static func _lists(t) -> void:
	t.check(SilenceWitnessDirector.WITNESS_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(SilenceWitnessDirector.WITNESS_ROLES == ROLES, "the director's roles are the table's")
	t.check(SilenceWitnessDirector.new().talk_rows() == WitnessScenes.ROWS, "the Hunt has its own words, not The Bell-Ringers'")


static func _waiting(t) -> void:
	var s := Silence._world()
	var d: SilenceWitnessDirector = s.d
	var c := Warning._cast(d)
	t.check(c.now.get(&"waiting", false) and c.voices.get(&"home") == d.doors[0] and not c.people.has(&"teller"), "four houses wait")
	t.check(c.places.size() == 4 and c.places.has(d.doors[3]), "danger near the doors")
	t.check(c.near.get(&"witness") == d.lantern_door() and c.near.get(&"bystander") == d.doors[0], "a witness at the Temple, bystanders by a house")
	var seen := TalkCast.new()
	seen.eye = d.doors[2]
	d.talk_cast(seen)
	t.check(seen.voices.get(&"home") == d.doors[2] and seen.near.get(&"bystander") == d.doors[2], "the house nearest the eye speaks")
	t.check(not c.now.get(&"tolled", false), "no bell")
	(s.rules as Rules).lantern.tolled = true
	t.check(Warning._is(d, &"tolled"), "the bell")
	for i in 4:
		d._send(i)
	c = Warning._cast(d)
	t.check(not c.now.get(&"waiting", false) and not c.voices.has(&"home"), "nobody waits once all are sent")
	Kit.done(s)


static func _walk(t) -> void:
	var s := Silence._world()
	var d: SilenceWitnessDirector = s.d
	var r := d.ringers[0] as WitnessDirector
	d._send(0)
	var man := r.messenger
	t.check(Warning._is(d, &"set_out") and Warning._holds(d, &"teller", [man]) and Warning._holds(d, &"mate", r.mates), "at the door")
	t.check(not Warning._is(d, &"walk") and Warning._cast(d).places.has(man.ground_pos), "not walking yet; danger near him")
	r.phase = WarningDirector.Phase.RUN
	t.check(man.ground_pos.distance_to(d.lantern_door()) > SilenceWitnessDirector.TALK_NEAR, "the west house is far from the Temple")
	var c := Warning._cast(d)
	t.check(c.now.get(&"walk", false) and not c.now.get(&"near", false) and not c.now.get(&"set_out", false), "on the way")
	man.ground_pos = d.lantern_door() + Vector2(0.0, 2.0)
	t.check(Warning._is(d, &"near") and not Warning._is(d, &"walk") and Warning._holds(d, &"teller", [man]), "nearly there")
	var one: Person = r.mates[0]
	one.inside = true
	t.check(Warning._holds(d, &"mate", [r.mates[1]]), "a mate indoors says nothing")
	Kit.free_body(s, one)
	t.check(Warning._holds(d, &"mate", [r.mates[1]]), "nor freed")
	man.inside = true
	t.check(not Warning._is(d, &"near") and not Warning._is(d, &"walk") and Warning._holds(d, &"teller", []), "sheltering, he says nothing")
	man.inside = false
	d._send(1)
	var o := d.ringers[1] as WitnessDirector
	t.check(Warning._is(d, &"set_out") and Warning._holds(d, &"teller", [o.messenger]), "a crew at its door takes the words")
	r.in_temple = true
	t.check(Warning._holds(d, &"teller", [man]), "the one at the Temple's door says the last word")
	r.in_temple = false
	(s.crowd as Crowd)._field.kill(man, &"fire")
	t.check(Warning._holds(d, &"teller", [o.messenger]), "a dead man says nothing")
	Kit.free_body(s, man)
	t.check(Warning._holds(d, &"teller", [o.messenger]), "nor a freed one")
	Kit.done(s)


static func _relay(t) -> void:
	var s := Silence._world()
	var d: SilenceWitnessDirector = s.d
	var r := Silence._out(s, 0)
	var man := r.messenger
	var mate: Person = r.mates[0]
	Silence._clear_round(s, man, [mate])
	Kit.arrive(mate, man.ground_pos + Vector2(1.0, 0.0))
	(s.crowd as Crowd)._field.kill(man, &"doom")
	Kit.run_for(s, 0.3)
	t.check(r.relays == 1 and r.messenger == mate, "his mate runs on")
	var c := Warning._cast(d)
	t.check(c.now.get(&"relay", false) and Warning._holds(d, &"runner", [mate]) and Warning._holds(d, &"teller", [])
		and not c.now.get(&"walk", false), "a runner, not a teller")
	mate.inside = true
	t.check(not Warning._is(d, &"relay") and Warning._holds(d, &"runner", []), "indoors, nothing")
	Kit.done(s)


static func _stopped(t) -> void:
	var s := Silence._world()
	var d: SilenceWitnessDirector = s.d
	var r := d.ringers[0] as WitnessDirector
	t.check(not Warning._is(d, &"one_stopped") and Warning._holds(d, &"offduty", []), "none stopped")
	var out := Silence._out(s, 0)
	var mates := out.mates.duplicate()
	Silence._stop(s, out)
	for k in mates.size():
		Kit.arrive(mates[k], d.doors[0] + Vector2(0.4 * k, 0.0))  # (the clearing may push one beyond the walls, where nobody is heard)
	t.check(r.warning_dead and Warning._is(d, &"one_stopped") and not Warning._is(d, &"three_stopped"), "one stopped")
	t.check(Warning._holds(d, &"offduty", mates) and Warning._holds(d, &"mate", []), "his mates are off duty")
	Kit.free_body(s, mates[0])
	t.check(Warning._holds(d, &"offduty", [mates[1]]), "a freed one is skipped")
	for i in [1, 2]:
		Silence._stop(s, Silence._out(s, i))
	t.check(Warning._is(d, &"three_stopped") and Warning._is(d, &"one_stopped") and Warning._is(d, &"waiting"), "only the last house knows")
	d._send(3)
	t.check(Warning._is(d, &"three_stopped") and not Warning._is(d, &"one_stopped"), "and on the way it is still alone")
	Kit.done(s)


static func _read_only(t) -> void:
	var s := Silence._world()
	var d: SilenceWitnessDirector = s.d
	Silence._out(s, 0)
	var all: Array = [d]
	all.append_array(d.ringers)
	var before := Ringers._state(all)
	var world := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(before.size() > 100 and Ringers._state(all) == before, "200 asks change no variable of the director or its witnesses")
	t.check(ClarityKit.snapshot(s) == world, "nor the world")
	Kit.done(s)
