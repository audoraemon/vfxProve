extends RefCounted
## The board's Warning's answer to Mission Talk: who is who (StarfallDirector.talk_cast()), which moments are true and when, what its
## subclass answers and that the answer only reads. The world is test_starfall.gd's, with a Herald Lantern where the bell matters.

const Starfall := preload("res://tests/test_starfall.gd")
const Herald := preload("res://tests/test_herald.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const ClarityKit := preload("res://tests/clarity_kit.gd")

const MOMENTS: Array[StringName] = [&"star", &"post", &"escorted", &"keeper", &"run", &"relay", &"told", &"tolled", &"herald",
	&"dreamt", &"one_stopped"]
const ROLES: Array[StringName] = [&"watchman", &"escort", &"keeper", &"runner", &"teller", &"herald", &"dreamer", &"witness"]


static func run(t) -> void:
	_lists(t)
	_posts(t)
	_absent(t)
	_escorts(t)
	_running_and_relay(t)
	_drawn_out(t)
	_keeper_carries(t)
	_told(t)
	_tolled(t)
	_own_herald(t)
	_stopped(t)
	_read_only(t)
	_guided(t)
	Person.frame_no = -1


static func _cast(d: MissionDirector) -> TalkCast:
	var c := TalkCast.new()
	d.talk_cast(c)
	return c


static func _is(d: MissionDirector, moment: StringName) -> bool:
	return _cast(d).now.get(moment, false)


## Whether exactly the people of `want` hold `role`.
static func _holds(d: MissionDirector, role: StringName, want: Array) -> bool:
	var got: Array = _cast(d).people.get(role, [])
	if got.size() != want.size():
		return false
	for one: Variant in want:
		if not got.has(one):
			return false
	return true


## A board night just after the star, with a Herald Lantern.
static func _night(tier := 0, after := StarfallDirector.OMEN_AT + 0.5) -> Dictionary:
	var s := Starfall._world(tier)
	var lw := LanternWatch.new().setup(s.rules, s.crowd, s.town, null, LanternWatch.KIND_HERALD)
	(s.rules as Rules).lantern = lw
	s["lw"] = lw
	Starfall._run(s, after)
	return s


## Star `i`'s watchman tells the keeper at the tower's foot.
static func _deliver(s: Dictionary, i: int) -> WarningDirector:
	var d: StarfallDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var w := d.stars[i]
	w.set_off()
	Kit.arrive(bell.keeper, bell.foot)
	Kit.arrive(w.messenger, bell.foot + Vector2(0.3, 0.0))
	Starfall._run(s, 1.0)
	return w


static func _lists(t) -> void:
	t.check(StarfallDirector.TALK_MOMENTS == MOMENTS, "the director's moments are the table's")
	t.check(StarfallDirector.TALK_ROLES == ROLES, "the director's roles are the table's")


static func _posts(t) -> void:
	var s := Starfall._world()
	var d: StarfallDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	t.check(_cast(d).now.is_empty() and _cast(d).people.is_empty(), "nothing before the first step")
	Starfall._run(s, 0.1)
	var keeper: Person = bell.keeper
	t.check(_is(d, &"keeper") and _holds(d, &"keeper", [keeper]), "the keeper waits, told nothing")
	t.check(not _is(d, &"star") and not _is(d, &"post") and _holds(d, &"watchman", []), "no watchman's words before the star")
	Starfall._run(s, StarfallDirector.OMEN_AT)
	var men: Array = d.stars.map(func(w: WarningDirector) -> Person: return w.watchman)
	t.check(_is(d, &"star") and _is(d, &"post") and not _is(d, &"escorted") and _holds(d, &"watchman", men), "the star, three at their posts")
	var c := _cast(d)
	t.check(c.near.get(&"witness") == d.lantern_door(), "a witness of the end is sought at the Temple's door")
	t.check(c.places.size() == 4 and c.places.has(d.stars[0].gate_spot) and c.places.has(bell.foot), "danger near the posts held and the bell's foot")
	t.check(c.near.get(&"bystander") == bell.foot, "bystanders alone are sought at the foot when nobody knows where the player looks")
	var seen := TalkCast.new()
	seen.eye = Vector2(1.0, 2.0)
	d.talk_cast(seen)
	t.check(seen.near.get(&"bystander") == Vector2(1.0, 2.0), "else where the player looks")
	t.check(_holds(d, &"runner", []) and not _is(d, &"run") and not _is(d, &"tolled") and not _is(d, &"herald") and not _is(d, &"told"),
		"nothing else yet")
	Starfall._done(s)


static func _absent(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var a := d.stars[0].watchman
	var b := d.stars[1].watchman
	var c := d.stars[2].watchman
	a.inside = true
	t.check(_holds(d, &"watchman", [b, c]), "a watchman indoors says nothing")
	a.inside = false
	var at := a.ground_pos
	a.ground_pos = Vector2(0.0, 40.0)
	t.check(_holds(d, &"watchman", [b, c]), "nor one outside the walls")
	a.ground_pos = at
	Kit.free_body(s, a)
	Kit.free_body(s, bell.keeper)
	t.check(_holds(d, &"watchman", [b, c]) and _is(d, &"post"), "a freed watchman is skipped")
	t.check(_holds(d, &"keeper", []) and not _is(d, &"keeper"), "and a freed keeper")
	(s.crowd as Crowd)._field.kill(b, &"fire")
	(s.crowd as Crowd)._field.kill(c, &"fire")
	t.check(_holds(d, &"watchman", []) and not _is(d, &"post"), "dead men say nothing")
	Starfall._done(s)


static func _escorts(t) -> void:
	var s := _night(2)
	var d: StarfallDirector = s.d
	var men: Array = d.stars.map(func(w: WarningDirector) -> Person: return w.watchman)
	var escorts: Array = d.stars.map(func(w: WarningDirector) -> Person: return w.escorts[0])
	t.check(_is(d, &"escorted") and _holds(d, &"escort", escorts) and _holds(d, &"watchman", men), "Tier 2: three men, three escorts")
	(escorts[0] as Person).inside = true
	t.check(_holds(d, &"escort", [escorts[1], escorts[2]]), "an escort indoors is skipped")
	Kit.free_body(s, escorts[1])
	t.check(_holds(d, &"escort", [escorts[2]]), "and a freed one")
	d.stars[2].set_off()
	t.check(not _is(d, &"escorted") and _holds(d, &"escort", []), "no escort's words once his man runs")
	Starfall._done(s)


static func _running_and_relay(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var crowd: Crowd = s.crowd
	var w := d.stars[0]
	var man := w.watchman
	w.set_off()
	var c := _cast(d)
	t.check(c.now.get(&"run", false) and not c.now.get(&"relay", false) and _holds(d, &"runner", [man]), "a watchman runs")
	t.check(c.near.get(&"bystander") == man.ground_pos, "those who watch him run are sought by him")
	t.check(not _holds(d, &"watchman", [man, d.stars[1].watchman, d.stars[2].watchman]) and _is(d, &"keeper"), "he is off his post")
	man.inside = true
	t.check(not _is(d, &"run") and _holds(d, &"runner", []), "a runner indoors says nothing")
	man.inside = false
	var other: Person = null
	for p: Person in crowd.citizens:
		if p.is_alive() and not p.inside and not p.is_child() and p != man and p != crowd.bell.keeper and not d.appointed().has(p):
			other = p
			break
	Starfall._clear_round(s, man.ground_pos, [man, other])
	Kit.arrive(other, man.ground_pos + Vector2(0.5, 0.0))
	crowd._field.kill(man, &"fire")
	Starfall._run(s, 0.5)
	t.check(w.relays == 1 and w.messenger == other, "a seen death passes it on")
	t.check(_is(d, &"relay") and not _is(d, &"run") and _holds(d, &"runner", [other]), "a relay")
	d.stars[1].set_off()
	t.check(_is(d, &"relay") and not _is(d, &"run") and _holds(d, &"runner", [other]), "beside a relay the first runner keeps quiet")
	other.inside = true
	t.check(_is(d, &"run") and not _is(d, &"relay") and _holds(d, &"runner", [d.stars[1].watchman]), "the relay gone in, the other runs")
	w.escort_replaced = true
	other.inside = false
	t.check(not _is(d, &"relay") and _holds(d, &"runner", [d.stars[1].watchman]), "an escort's taking over is no death: no relay")
	Kit.free_body(s, other)
	t.check(not _is(d, &"relay") and _holds(d, &"runner", [d.stars[1].watchman]), "a freed runner is skipped")
	Starfall._done(s)


## A watchman who goes out to a body by his gate walks away from the bell, his set-off come or not: no runner.
static func _drawn_out(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var w := d.stars[1]
	var man := w.watchman
	var guard := Starfall._guard_at(s, Vector2(2.7, 17.2))
	(s.field as EnemyField).kill(guard, &"lightning", guard.ground_pos)
	w.set_off()
	t.check(w.phase == WarningDirector.Phase.RUN and w._drawn_to != Vector2.INF and man.ground_pos.y < 17.0, "drawn out, his set-off come")
	t.check(not _is(d, &"run") and not _is(d, &"relay") and _holds(d, &"runner", []), "no runner on the way to the body")
	Starfall._done(s)


static func _keeper_carries(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var bell: BellNetwork = (s.crowd as Crowd).bell
	var keeper: Person = bell.keeper
	d.stars[0].set_off()
	d.stars[0].messenger = keeper
	d.stars[0].relays = 1
	t.check(_holds(d, &"runner", []) and not _is(d, &"relay"), "the keeper who carries it is no runner")
	d.stars[1].set_off()
	Kit.free_body(s, keeper)
	t.check(_holds(d, &"keeper", []) and _holds(d, &"runner", [d.stars[1].messenger]) and _is(d, &"run"),
		"a freed keeper who carried it is skipped")
	Starfall._done(s)


static func _told(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var keeper: Person = (s.crowd as Crowd).bell.keeper
	var man := d.stars[0].watchman
	var w := _deliver(s, 0)
	t.check(w.phase == WarningDirector.Phase.DELIVERED, "the keeper is told")
	t.check(_is(d, &"told") and not _is(d, &"keeper") and _holds(d, &"keeper", [keeper]), "told: he still has the role")
	t.check(_holds(d, &"teller", [man]) and _holds(d, &"runner", []) and not _is(d, &"run"), "the one who told him")
	man.inside = true
	t.check(_holds(d, &"teller", []), "a teller indoors says nothing")
	man.inside = false
	Kit.free_body(s, man)
	t.check(_holds(d, &"teller", []) and _is(d, &"told"), "nor a freed one")
	(s.rules as Rules).main_done = true
	t.check(_holds(d, &"keeper", []), "after a win nobody says that nobody came to a keeper who was told")
	Starfall._done(s)


static func _tolled(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var keeper: Person = (s.crowd as Crowd).bell.keeper
	var w := _deliver(s, 0)
	Herald._ring(s)
	Starfall._run(s, 0.2)
	t.check(_is(d, &"tolled") and _is(d, &"herald") and _holds(d, &"herald", [keeper]), "the bell: the keeper is the Herald")
	t.check(not _is(d, &"told") and not _is(d, &"keeper") and _holds(d, &"keeper", []), "and no keeper's words after the toll")
	d.stars[1].set_off()
	var runner := d.stars[1].messenger
	t.check(d.stars[1].herald_open() and not _is(d, &"run") and _holds(d, &"runner", []) and _holds(d, &"herald", [keeper, runner]),
		"a later watchman is a Herald too, not a runner")
	d.stars[1].relays = 1
	t.check(not _is(d, &"relay"), "a Herald's relay is no run for the bell")
	keeper.inside = true
	t.check(_is(d, &"herald") and _holds(d, &"herald", [runner]), "a Herald indoors says nothing, and is still on his way")
	Kit.free_body(s, keeper)
	Kit.free_body(s, runner)
	t.check(_holds(d, &"herald", []) and w.rules != null, "freed Heralds are skipped")
	Starfall._done(s)


static func _own_herald(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var keeper: Person = (s.crowd as Crowd).bell.keeper
	t.check(not _is(d, &"herald"), "no Herald yet")
	Herald._ring(s)
	Starfall._run(s, 0.2)
	var lw: LanternWatch = s.lw
	t.check(lw.heralds.size() == 1 and _is(d, &"herald") and _holds(d, &"herald", [keeper]), "the keeper who rang unasked is a Herald")
	lw.heralds[0].dead = true
	t.check(not _is(d, &"herald") and _holds(d, &"herald", []), "no more once his report is ended")
	Starfall._done(s)


static func _stopped(t) -> void:
	var s := _night()
	var d: StarfallDirector = s.d
	var man := d.stars[0].watchman
	var rest: Array = [d.stars[1].watchman, d.stars[2].watchman]
	t.check(not _is(d, &"dreamt") and not _is(d, &"one_stopped"), "none stopped yet")
	d.stars[0]._dreamt()
	t.check(_is(d, &"dreamt") and _holds(d, &"dreamer", [man]) and _is(d, &"one_stopped") and _holds(d, &"watchman", rest), "he dreamt it")
	man.inside = true
	t.check(not _is(d, &"dreamt") and _holds(d, &"dreamer", []) and _is(d, &"one_stopped"), "a dreamer indoors says nothing")
	man.inside = false
	Kit.free_body(s, man)
	t.check(not _is(d, &"dreamt") and _holds(d, &"dreamer", []), "nor a freed one")
	d.stars[1].set_off()
	d.stars[2].set_off()
	t.check(not _is(d, &"one_stopped") and not _is(d, &"post"), "nobody left at a post")
	Starfall._done(s)


static func _read_only(t) -> void:
	var s := _night(2)
	var d: StarfallDirector = s.d
	_deliver(s, 0)
	d.stars[1].set_off()
	var before := _state(d)
	var world := ClarityKit.snapshot(s)
	for k in 200:
		d.talk_cast(TalkCast.new())
	t.check(before.size() > 100 and _state(d) == before, "200 asks change no variable of the director or its warnings")
	t.check(ClarityKit.snapshot(s) == world, "nor the world")
	Starfall._done(s)


## Every script variable of the director and of its warnings, as text.
static func _state(d: StarfallDirector) -> Array:
	var out: Array = []
	var all: Array = [d]
	all.append_array(d.stars)
	for one: Object in all:
		for p: Dictionary in one.get_property_list():
			if int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out.append(str(one.get(String(p.name))))
	return out


static func _guided(t) -> void:
	var d := TutorialNightDirector.new()
	var c := TalkCast.new()
	d.talk_cast(c)
	t.check(d.talk_rows().is_empty() and c.now.is_empty() and c.people.is_empty() and c.near.is_empty(), "the guided night is silent")
	t.check(StarfallDirector.new().talk_rows() == WarningScenes.ROWS, "the board's Warning has its words")
