extends RefCounted
## The Feud's answer to Mission Talk: which moments are true and when, who holds each role, and that the answer only reads. The world is
## test_feud.gd's: the patrols stand (march false) and the captains stay at the Hall unless a case moves them.

const Feud := preload("res://tests/test_feud.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const Tier2Kit := preload("res://tests/tier2_kit.gd")

const MOMENTS: Array[StringName] = [&"truce", &"hall", &"signing_soon", &"waiting", &"blame", &"grudge", &"fight", &"shame",
	&"errand", &"calming", &"brawl", &"bruised", &"captain_lost", &"abbot_lost", &"captain_new", &"abbot_new", &"tolled"]
const ROLES: Array[StringName] = [&"watch", &"warden", &"accuser", &"blamed", &"angrywatch", &"angrywarden", &"brawlwatch",
	&"brawlwarden", &"captain", &"abbot", &"witness"]


static func run(t) -> void:
	_lists(t)
	_start(t)
	_men_gone(t)
	_grudge(t)
	_concord(t)
	_waiting(t)
	_errand(t)
	_blame(t)
	_post(t)
	_victim(t)
	_fight(t)
	_shame(t)
	_brawl(t)
	_lost(t)
	_tolled(t)
	_cries(t)
	_far_captains(t)
	_read_only(t)
	Person.frame_no = -1


static func _cast(d: FeudDirector, eye := Vector2.INF) -> TalkCast:
	var c := TalkCast.new()
	c.eye = eye
	d.talk_cast(c)
	return c


static func _is(d: FeudDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


static func _got(d: FeudDirector, role: StringName, eye := Vector2.INF) -> Array:
	return _cast(d, eye).people.get(role, [])


## Whether exactly the people of `want` hold `role`.
static func _holds(d: FeudDirector, role: StringName, want: Array, eye := Vector2.INF) -> bool:
	var got := _got(d, role, eye)
	return got.size() == want.size() and want.all(func(one: Variant) -> bool: return got.has(one))


## The men of `side` of the districts `of`.
static func _men(d: FeudDirector, side: int, of := [0, 1, 2]) -> Array:
	var out: Array = []
	for i: int in of:
		var col := d._column(i)
		out.append_array([col[0], col[2]] if side == FeudDirector.WATCH else [col[1], col[3]])
	return out


static func _lists(t) -> void:
	t.check(FeudDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(FeudDirector.TALK_ROLES == ROLES, "the director's roles are the table's")
	t.check(FeudDirector.new().talk_rows() == FeudScenes.ROWS, "its words are FeudScenes'")


static func _start(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var c := _cast(d)
	var now := c.now.keys()
	t.check(now.size() == 2 and now.has(&"hall") and now.has(&"truce"), "at the start: the truce, the captains at the Hall, nothing else (%s)" % [now])
	t.check(_holds(d, &"watch", _men(d, FeudDirector.WATCH)) and _holds(d, &"warden", _men(d, FeudDirector.WARDENS)),
		"every patrol's watchmen and wardens")
	t.check(_holds(d, &"captain", [d.captains[0]]) and _holds(d, &"abbot", [d.captains[1]]) and c.people.size() == 4 and c.voices.is_empty(),
		"the two captains, no other role (%s)" % [c.people.keys()])
	t.check(c.places.size() == 4 and c.places.has(d.hall_front) and c.near.is_empty(), "danger at the three patrols and the Hall's front")
	ClarityKit.done(s)


## One who dies, goes indoors, leaves the walls or is freed holds no role; a patrol with one side gone is at no truce.
static func _men_gone(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var one := Feud._man(d, 0, 0)
	var stand := one.ground_pos
	one.inside = true
	t.check(not _got(d, &"watch").has(one), "not one indoors")
	one.inside = false
	Kit.arrive(one, ClarityKit.outside_point(stand))
	t.check(not _got(d, &"watch").has(one), "nor outside the walls")
	Kit.arrive(one, stand)
	(s.crowd as Crowd)._field.kill(one, &"fire")
	t.check(not _got(d, &"watch").has(one) and _got(d, &"watch").size() == 5, "nor a dead one")
	Kit.free_body(s, Feud._man(d, 0, 2))
	t.check(_got(d, &"watch").size() == 4 and _holds(d, &"warden", _men(d, FeudDirector.WARDENS, [1, 2])),
		"a freed one is skipped, and a patrol of one side only is at no truce")
	ClarityKit.done(s)


static func _grudge(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	t.check(not _is(d, &"grudge") and _got(d, &"angrywatch").is_empty(), "no grudge yet")
	d.ledger.offer(0, &"blamed", &"sky", 900)
	t.check(_is(d, &"grudge") and _is(d, &"truce") and _holds(d, &"angrywatch", _men(d, 1, [0])) and _holds(d, &"angrywarden", _men(d, 2, [0])),
		"the first patrol has a grudge: its men are the angry ones")
	t.check(_holds(d, &"watch", _men(d, 1, [1, 2])) and _holds(d, &"warden", _men(d, 2, [1, 2])), "and the other two keep the truce")
	d.ledger.calm(0, 100.0)
	t.check(not _is(d, &"grudge") and _got(d, &"angrywarden").is_empty() and _got(d, &"warden").size() == 6, "calmed: the truce again")
	for i in 3:
		d.ledger.offer(i, &"blamed", &"sky", 901 + i)
	t.check(not _is(d, &"truce") and _got(d, &"watch").is_empty(), "all three have a grudge: no truce")
	ClarityKit.done(s)


static func _concord(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	d.timeline._elapsed = FeudDirector.CONCORD_AT - FeudDirector.TALK_SOON - 0.5
	t.check(_is(d, &"hall") and not _is(d, &"signing_soon"), "more than 45 s: the Hall, not yet soon")
	d.timeline._elapsed = FeudDirector.CONCORD_AT - FeudDirector.TALK_SOON
	t.check(_is(d, &"signing_soon") and _is(d, &"hall") and not _is(d, &"waiting"), "45 s left: nearly time")
	var held := d.captains[0]
	var at := held.ground_pos
	Kit.arrive(held, d.hall_front + Vector2(0.0, 9.0))
	t.check(not _is(d, &"hall") and not _is(d, &"signing_soon") and _got(d, &"captain") == [held], "one away: neither; he still has his role")
	Kit.arrive(held, at)
	held.sleep(3.0)
	t.check(not _is(d, &"hall"), "asleep at the Hall he does not stand there")
	held.wake()
	d._errand = 0
	t.check(not _is(d, &"hall"), "called away: not the Hall")
	d._errand = -1
	d._concord = true
	t.check(not _is(d, &"hall") and not _is(d, &"signing_soon"), "signed: over")
	ClarityKit.done(s)


static func _waiting(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var watch := d.captains[0]
	var temple := d.captains[1]
	var home := watch.ground_pos
	Kit.arrive(temple, d.hall_front + Vector2(0.0, 9.0))
	t.check(not _is(d, &"waiting"), "not due: nobody waits")
	d.timeline._elapsed = FeudDirector.CONCORD_AT - 0.5
	t.check(_is(d, &"waiting") and _holds(d, &"captain", [watch]) and _got(d, &"abbot").is_empty(), "due, one there: only he speaks")
	Kit.arrive(temple, home + Vector2(1.0, 0.0))
	t.check(not _is(d, &"waiting") and _got(d, &"abbot") == [temple], "both there: no waiting")
	Kit.arrive(watch, d.hall_front + Vector2(0.0, 9.0))
	t.check(_is(d, &"waiting") and _holds(d, &"abbot", [temple]) and _got(d, &"captain").is_empty(), "the other way round")
	Kit.arrive(temple, d.hall_front + Vector2(0.0, 9.0))
	t.check(not _is(d, &"waiting"), "neither there: nobody to say it")
	Kit.arrive(temple, home + Vector2(1.0, 0.0))
	Kit.free_body(s, watch)
	t.check(not _is(d, &"waiting") and _is(d, &"captain_lost"), "the Watch's gone for good: the abbot does not say the Watch takes its time")
	ClarityKit.done(s)


static func _errand(t) -> void:
	var s := Feud._world(0, false, true)
	var d := Feud._d(s)
	t.check(not _is(d, &"errand") and not _is(d, &"calming"), "no errand")
	d.ledger.offer(0, &"blamed", &"sky", 900)
	d.ledger.offer(1, &"blamed", &"sky", 901)
	d._errand = 0
	t.check(_is(d, &"errand") and not _is(d, &"calming") and _got(d, &"angrywatch").size() == 4, "on their way; two angry streets")
	for k in 2:
		Kit.arrive(d.captains[k], d.heart(0) + Vector2(0.5 * k, 0.0))
	t.check(_is(d, &"calming") and not _is(d, &"errand"), "both there: calming")
	t.check(_holds(d, &"angrywatch", _men(d, 1, [0])) and _holds(d, &"angrywarden", _men(d, 2, [0])), "the angry ones are that street's")
	d.captains[1].sleep(3.0)
	t.check(not _is(d, &"calming") and not _is(d, &"errand"), "one asleep: neither")
	d.captains[1].wake()
	d._errand = -1
	t.check(not _is(d, &"calming") and not _is(d, &"errand"), "done")
	ClarityKit.done(s)


static func _blame(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	t.check(not _is(d, &"blame") and _got(d, &"accuser").is_empty() and _got(d, &"blamed").is_empty(), "nobody is blamed")
	var warden := Feud._man(d, 1, 1)
	d._mark_blamed(warden)
	t.check(_is(d, &"blame") and _holds(d, &"blamed", [warden]) and _holds(d, &"accuser", _men(d, 1, [1])), "the warden, and his patrol's watch")
	var watch := Feud._man(d, 2, 0)
	d._mark_blamed(watch)
	t.check(_holds(d, &"blamed", [watch], watch.ground_pos) and _holds(d, &"accuser", _men(d, 2, [2]), watch.ground_pos),
		"of two, the one nearest the eye, with his own patrol")
	watch.inside = true
	t.check(_holds(d, &"blamed", [warden]), "one indoors is not named")
	watch.inside = false
	d._clock += FeudDirector.BLAMED_SHOW + 0.1
	t.check(not _is(d, &"blame") and _got(d, &"blamed").is_empty(), "the plate gone: over")
	ClarityKit.done(s)


## The man whose harm raised the plate is no accuser: his partner is, and with the partner gone there is none.
static func _victim(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var victim := Feud._man(d, 0, 1)
	var e := WitnessLog._event("ember", victim.ground_pos, d.witness_log._time, [Feud._man(d, 0, 3), Feud._man(d, 0, 0)] as Array[Person],
		[] as Array[Person])
	e["factions"] = {&"watch": Feud._man(d, 0, 0), &"wardens": victim}
	d._pending["x:burn"] = {"m": victim, "token": "burn", "age": 0.0, "pos": victim.ground_pos}
	d.witness_log._log(e)
	e.witnesses.append(victim)
	d._read(0.05)
	var mate := Feud._man(d, 0, 3)
	t.check(_is(d, &"blame") and _holds(d, &"accuser", [mate]), "the hurt warden's partner accuses, not he")
	mate.inside = true
	t.check(_is(d, &"blame") and _got(d, &"accuser").is_empty(), "nobody else of his side: no accuser")
	ClarityKit.done(s)


## A blame for a building struck names no man hurt: the words ("him") do not fit, so the moment is not told.
static func _post(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var yard := -1
	for i in d.patrols.size():
		if int(d.patrols[i].beat) == 1:
			yard = i
	var at := d._post(Structure.Kind.BARRACKS).center()
	var col := d._column(yard)
	var put := [Vector2(-3.0, 0.0), Vector2(0.0, 2.0), Vector2(-3.0, 2.0), Vector2(2.0, 3.0)]
	for k in 4:
		Kit.arrive(col[k] as Person, at + (put[k] as Vector2))
	Tier2Kit.cast(s, "hellspark", at)
	var told := false
	var plated := false
	for i in 40:
		Tier2Kit.walk(s, 0.1)
		told = told or _is(d, &"blame")
		for v: Variant in d._men():
			plated = plated or is_instance_valid(v) and d.blamed_plate(v) == "BLAMED"
	t.check(plated and d.ledger.grudge(yard) > 0.0 and not told, "the Watch House burns: a plate and a grudge, but no blame is told")
	d._clock += FeudDirector.BLAMED_SHOW
	var man := Feud._man(d, 0, 1)
	d._mark_blamed(man)
	t.check(_is(d, &"blame"), "a later blame on a man is told")
	ClarityKit.done(s)


static func _fight(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var warden := Feud._man(d, 0, 1)
	var other := Feud._man(d, 0, 0)
	t.check(not _is(d, &"fight") and not _cast(d).near.has(&"bystander"), "no fight")
	warden.whisper_fight(other, 8.0, Person.SOLDIER_BLOW)
	var c := _cast(d)
	t.check(c.now.get(&"fight", false) and c.near.get(&"bystander") == warden.ground_pos, "a man set on the other side: a fight, seen there")
	d._brawlers[warden.get_instance_id()] = true
	t.check(not _is(d, &"fight"), "a brawl's blow is not this moment")
	d._brawlers.clear()
	Kit.free_body(s, other)
	t.check(not _is(d, &"fight"), "his man gone: no fight")
	ClarityKit.done(s)


static func _shame(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var warden := Feud._man(d, 0, 1)
	for mind: Person.Mind in [Person.Mind.PANIC, Person.Mind.FLEE]:
		warden.mind = mind
		t.check(_is(d, &"shame") and _holds(d, &"watch", _men(d, 1, [0])) and _got(d, &"warden").is_empty(),
			"a warden runs: his patrol's watchmen see it (%d)" % mind)
	Feud._man(d, 0, 0).mind = Person.Mind.PANIC
	t.check(_holds(d, &"watch", [Feud._man(d, 0, 2)]), "a watchman running too does not laugh")
	Feud._man(d, 0, 2).mind = Person.Mind.FLEE
	t.check(not _is(d, &"shame"), "no calm watchman: no shame")
	warden.mind = Person.Mind.DUTY
	Feud._man(d, 0, 0).mind = Person.Mind.DUTY
	t.check(not _is(d, &"shame") and _got(d, &"warden").size() == 6, "the warden back: over")
	ClarityKit.done(s)


static func _brawl(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	t.check(not _is(d, &"brawl") and not _is(d, &"bruised") and _got(d, &"brawlwatch").is_empty(), "no brawl")
	d._offer(0, &"blamed", &"sky", 900)
	d._offer(0, &"blamed", &"fire", 901)
	var c := _cast(d)
	t.check(c.now.get(&"brawl", false) and not c.now.get(&"bruised", false) and not c.now.get(&"grudge", false) and not c.now.get(&"fight", false),
		"the brawl, and neither grudge nor a lone fight")
	t.check(_holds(d, &"brawlwatch", _men(d, 1, [0])) and _holds(d, &"brawlwarden", _men(d, 2, [0])) and c.near.has(&"bystander"),
		"its men, and a place to cry out from")
	t.check(_holds(d, &"watch", _men(d, 1, [1, 2])), "the other patrols keep the truce")
	d.patrols[0].brawl = 0.0
	t.check(_is(d, &"bruised") and not _is(d, &"brawl") and _is(d, &"truce") and _holds(d, &"brawlwatch", _men(d, 1, [0])),
		"over: bruised")
	d._offer(1, &"blamed", &"sky", 902)
	d._offer(1, &"blamed", &"fire", 903)
	t.check(_is(d, &"brawl") and _holds(d, &"brawlwatch", _men(d, 1, [1])), "a second brawl: those that shout are its own")
	ClarityKit.done(s)


static func _lost(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	t.check(not _is(d, &"captain_lost") and not _is(d, &"abbot_lost") and not _is(d, &"captain_new") and not _is(d, &"abbot_new"), "both captains")
	var first := d.captains[0]
	(s.crowd as Crowd)._field.kill(first, &"doom")
	t.check(_is(d, &"captain_lost") and _got(d, &"captain").is_empty() and not _is(d, &"abbot_lost"), "the Watch's captain is lost")
	Tier2Kit.run(s, 0.2)
	t.check(_is(d, &"captain_lost") and not _is(d, &"captain_new"), "nobody has taken the place yet")
	Tier2Kit.walk(s, FeudDirector.REPLACE_SECONDS + 0.5)
	var second := d.captains[0]
	t.check(second != null and _is(d, &"captain_new") and not _is(d, &"captain_lost") and _holds(d, &"captain", [second]), "the second one is there")
	second.inside = true
	t.check(not _is(d, &"captain_new") and _got(d, &"captain").is_empty(), "not indoors")
	second.inside = false
	Kit.free_body(s, second)
	t.check(_is(d, &"captain_lost") and not _is(d, &"captain_new"), "freed: lost again")
	Tier2Kit.run(s, 0.2)
	t.check(_is(d, &"captain_lost"), "and nobody comes")
	(s.crowd as Crowd)._field.kill(d.captains[1], &"doom")
	t.check(_is(d, &"abbot_lost") and _got(d, &"abbot").is_empty(), "the Temple's captain too")
	Tier2Kit.walk(s, FeudDirector.REPLACE_SECONDS + 0.7)
	t.check(_is(d, &"abbot_new") and not _is(d, &"abbot_lost") and _got(d, &"abbot").size() == 1, "its second one")
	ClarityKit.done(s)


static func _tolled(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_WATCH)
	(s.rules as Rules).lantern = lw
	t.check(not _is(d, &"tolled"), "no bell")
	lw.on_toll()
	t.check(_is(d, &"tolled"), "the bell: tolled")
	ClarityKit.done(s)


## The rows of a passer-by alone can be cast in a fight and in a brawl: the place in the cast is one where he is found.
static func _cries(t) -> void:
	var live := Settings.live_talk
	Settings.live_talk = true
	for case: Array in [[&"fight", "The patrol is fighting itself!"], [&"brawl", "The Watch and the Temple! Get inside!"]]:
		var s := Feud._world()
		var d := Feud._d(s)
		var row := {}
		for one: Dictionary in FeudScenes.ROWS:
			if (one.say as Array)[0][1] == case[1]:
				row = one
		var warden := Feud._man(d, 0, 1)
		if case[0] == &"fight":
			warden.whisper_fight(Feud._man(d, 0, 0), 8.0, Person.SOLDIER_BLOW)
		else:
			d._offer(0, &"blamed", &"sky", 900)
			d._offer(0, &"blamed", &"fire", 901)
		var crowd: Crowd = s.crowd
		for p in crowd.citizens:
			if d.district_of(p) < 0 and not d.captains.has(p) and not p.soldier and not p.is_child():
				p.mind = Person.Mind.CALM
				p.inside = false
				p.statuses.clear()
				Kit.arrive(p, warden.ground_pos + Vector2(1.5, 0.0))
				break
		var talk := MissionTalk.new().setup(null, crowd, 5)
		talk.rows = []
		talk.attach(d.rules)
		var c := talk._read(0)
		t.check(not row.is_empty() and c.now.get(case[0], false) and talk._cast(0, row, "") != null, "a passer-by cries out: %s" % case[1])
		talk.leave_town()
		talk.free()
		ClarityKit.done(s)
	Settings.live_talk = live


## In a brawl far off the captains shout at nobody; near it they do.
static func _far_captains(t) -> void:
	var s := Feud._world()
	var d := Feud._d(s)
	d._offer(0, &"blamed", &"sky", 900)
	d._offer(0, &"blamed", &"fire", 901)
	var man := Feud._man(d, 0, 0)
	var at := man.ground_pos
	for k in 2:
		Kit.arrive(d.captains[k], at - Vector2(0.0, MissionTalk.APART + 6.0))
	t.check(d._talk_there(d.captains[0]) and d._talk_there(d.captains[1]) and _got(d, &"captain").is_empty() and _got(d, &"abbot").is_empty(),
		"far from the brawl: silent")
	Kit.arrive(d.captains[0], at + Vector2(1.0, 0.0))
	t.check(_got(d, &"captain") == [d.captains[0]], "beside it: he speaks")
	(s.crowd as Crowd)._field.kill(d.captains[0], &"doom")
	t.check(_is(d, &"captain_lost") and _got(d, &"abbot").is_empty(), "the other lost, a brawl running: the far abbot is still silent")
	var live := Settings.live_talk
	Settings.live_talk = true
	var talk := MissionTalk.new().setup(null, s.crowd, 5)
	talk.rows = []
	talk.attach(d.rules)
	talk._read(0)
	var cast: Array = FeudScenes.ROWS.filter(func(row: Dictionary) -> bool:
		return row.when == &"brawl" and row.get("set", &"") == &"captain" and talk._cast(0, row, "") != null)
	t.check(cast.is_empty(), "no captain's brawl row can be cast from the Hall (%d)" % cast.size())
	talk.leave_town()
	talk.free()
	Settings.live_talk = live
	d.patrols[0].brawl = 0.0
	t.check(_got(d, &"abbot") == [d.captains[1]], "the brawl over: the abbot speaks of the loss from wherever he is")
	ClarityKit.done(s)


## Everything the director holds that a read could change, as text.
static func _private(d: FeudDirector) -> Dictionary:
	var out := {}
	for p: Dictionary in d.get_property_list():
		var name := String(p.name)
		if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE and (name.begins_with("_") or name in ["patrols", "captains"]):
			out[name] = str(d.get(name))
	return out


static func _read_only(t) -> void:
	var s := Feud._world(0, false, true)
	var d := Feud._d(s)
	d._offer(0, &"blamed", &"sky", 900)
	d._offer(1, &"blamed", &"sky", 901)
	d._offer(1, &"blamed", &"fire", 902)
	d._mark_blamed(Feud._man(d, 0, 1))
	(s.crowd as Crowd)._field.kill(d.captains[1], &"doom")
	Tier2Kit.run(s, 0.3)
	var vars := _private(d)
	var report := str(d.report())
	var tags := d.tags().map(func(m: MapTag) -> String: return m.label)
	var before := ClarityKit.snapshot(s)
	var events := d.witness_log.events().size()
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(vars.size() > 10 and _private(d) == vars, "200 asks change no variable of the director")
	t.check(str(d.report()) == report and d.tags().map(func(m: MapTag) -> String: return m.label) == tags, "nor its report or tags")
	t.check(ClarityKit.snapshot(s) == before and d.witness_log.events().size() == events, "nor the world")
	ClarityKit.done(s)
