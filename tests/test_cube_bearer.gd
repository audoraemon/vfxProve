extends RefCounted
## The Lantern bearer (Cube higher Awakens §3.1, Task 5): in his light a fright, a lure and a sleep end early; holds do not. The party stands
## still here (a pace hold) and its men are set down by hand, so the distances are exact.

const Rig := preload("res://tests/cube_rig.gd")
const FreedLog := preload("res://tests/freed_log.gd")

## The pace hold these tests stand the party with.
const HOLD := 991


static func run(t) -> void:
	_label(t)
	_wakes(t)
	_himself(t)
	_soldier_sleeps(t)
	_sleep_ends(t)
	_last_man_slept(t)
	_dies(t)
	_holds_last(t)
	_counts_restart(t)
	_freed(t)
	_only_marchers(t)
	_seen(t)
	City.use(&"aldermere")


## A cube_t2 Fight with one group (inquisitor and 3 soldiers, one the bearer) all in and standing still: the bearer at `at`, the other
## soldiers far off, the inquisitor 3.0 east of him.
static func _stage() -> Dictionary:
	var s := Rig.world("cube_t2")
	var d: CubeDirector = s.d
	var group: Array[Dictionary] = [{"entrance": 0, "soldiers": 3, "after": 0.0, "bearer": true, "breaker": false}]
	Rig.wave(s, group)
	d.begin()
	var party := d.party()
	Rig.until(s, 20.0, func() -> bool: return party.members().size() == 4)
	Rig.step(s, 1.0)
	var rule := d.rule(&"bearer") as CubeBearer
	var b := rule.bearer()
	var others: Array[Person] = []
	for p in party.members():
		p.hold_pace(HOLD, 0.0)
		if p.soldier and p != b:
			others.append(p)
	var at := d.maze.entrance_spawns()[0]
	if b != null:
		b.ground_pos = at
	for i in others.size():
		others[i].ground_pos = at + Vector2(9.0 + i, 0.0)
	party.inquisitor.ground_pos = at + Vector2(3.0, 0.0)
	s.merge({"rule": rule, "b": b, "inq": party.inquisitor, "others": others, "at": at, "party": party})
	return s


static func _frighten(p: Person) -> void:
	p.panic(p.ground_pos + Vector2(0.3, 0.0), 1.0, &"", true, false)


## Beside the inquisitor the bearer's name is the one that shows (the chamber says to stop him first), over his lantern; the
## inquisitor keeps his diamond.
static func _label(t) -> void:
	var s := _stage()
	var d: CubeDirector = s.d
	var b: Person = s.b
	var inq: Person = s.inq
	inq.ground_pos = b.ground_pos
	var view := Vector2(640.0, 360.0)
	for zoom: float in [0.5, 1.0, 2.0]:
		var xf := Transform2D(0.0, Vector2(zoom, zoom), 0.0, view * 0.5 - Iso.ground_to_screen(b.ground_pos) * zoom)
		var his := Hud.tag_layout(d.tags(), xf, view).filter(func(e: Dictionary) -> bool: return (e.tag as MapTag).label == CubeBearer.TAG)
		var theirs := Hud.tag_layout(d.tags(), xf, view).filter(func(e: Dictionary) -> bool: return (e.tag as MapTag).label == CubeDirector.TAG_INQUISITOR)
		t.check(his.size() == 1 and bool(his[0].show), "zoom %.1f: his name shows beside the inquisitor" % zoom)
		t.check(theirs.size() == 1 and theirs[0].mode == "map", "zoom %.1f: the inquisitor keeps his diamond" % zoom)
		var lamp_top: float = (xf * (b.get_global_transform() * b._draw_origin - Vector2(0.0, CubeBearer.POLE + CubeBearer.LAMP_CUT.size.y))).y
		t.check(his.size() == 1 and (his[0].c as Vector2).y + (his[0].tag as MapTag).size <= lamp_top + 1.0 and (his[0].label as Rect2).end.y <= lamp_top,
			"zoom %.1f: name and diamond clear of the lantern" % zoom)
	Rig.done(s)


static func _wakes(t) -> void:
	for kind: String in ["sleep", "panic", "lure"]:
		for far: float in [3.0, 5.0]:
			var s := _stage()
			var inq: Person = s.inq
			var rule: CubeBearer = s.rule
			t.check(s.b != null and s.b.soldier and rule.bearer() == s.b, "the wave brings its bearer")
			inq.ground_pos = s.at + Vector2(far, 0.0)
			match kind:
				"sleep": inq.sleep(20.0)
				"panic": _frighten(inq)
				"lure": inq.lure(inq.ground_pos, 20.0)
			var mind := inq.mind
			t.check(mind == {"sleep": Person.Mind.ASLEEP, "panic": Person.Mind.PANIC, "lure": Person.Mind.OBSERVE}[kind], "%s took" % kind)
			t.check(rule.in_light(inq) == (far < CubeBearer.RADIUS), "in the light at %.0f" % far)
			if far < CubeBearer.RADIUS:
				var took := Rig.until(s, 8.0, func() -> bool: return inq.mind != mind)
				t.check(took > 1.95 and took < 2.35, "%s ends after 2 s in the light (%.2f)" % [kind, took])
				inq.free_pace(HOLD)
				Rig.step(s, 1.0)
				t.check(inq.mind == Person.Mind.DUTY, "and he marches again (mind %d)" % inq.mind)
			else:
				Rig.step(s, 10.0)
				t.check(inq.mind == mind, "%s lasts 5 units off (mind %d)" % [kind, inq.mind])
			Rig.done(s)
	# A soldier goes back to his post.
	var s := _stage()
	var man: Person = s.others[0]
	man.ground_pos = s.at + Vector2(0.0, 2.0)
	man.sleep(20.0, true)
	Rig.step(s, 2.5)
	t.check(man.mind == Person.Mind.POST, "a soldier in a deep sleep wakes to his post (mind %d)" % man.mind)
	t.check(not man.come_to(), "come_to: false when nothing holds him")
	_frighten(man)
	t.check(man.come_to() and man.mind == Person.Mind.POST, "come_to ends a fright at once")
	Rig.done(s)


## A soldier out of the light sleeps his sleep out: the party does not order him awake.
static func _soldier_sleeps(t) -> void:
	var s := _stage()
	var man: Person = s.others[0]
	man.sleep(20.0)
	Rig.step(s, 6.0)
	t.check(man.is_asleep() and man.sleep_left() > 13.0, "out of the light a soldier sleeps on (mind %d)" % man.mind)
	Rig.done(s)


## His sleep over, he gets up and marches on: the party's orders are his again.
static func _sleep_ends(t) -> void:
	var s := _stage()
	var d: CubeDirector = s.d
	var man: Person = s.others[0]
	man.free_pace(HOLD)
	man.sleep(4.0)
	var at := man.ground_pos
	Rig.step(s, 3.0)
	t.check(man.is_asleep() and man.ground_pos.distance_to(at) < 0.05, "asleep, he lies where he was (mind %d)" % man.mind)
	Rig.step(s, 2.0)
	t.check(not man.is_asleep(), "the sleep ends and he gets up (mind %d)" % man.mind)
	var from := man.ground_pos.distance_to(d.maze.tree_at())
	Rig.step(s, 4.0)
	t.check(man.ground_pos.distance_to(d.maze.tree_at()) < from - 1.0, "and marches on (%.1f nearer the tree)" % (from - man.ground_pos.distance_to(d.maze.tree_at())))
	Rig.done(s)


## Every other man of the wave dead and the last one asleep: the wave still ends.
static func _last_man_slept(t) -> void:
	var s := _stage()
	var d: CubeDirector = s.d
	var man: Person = s.others[0]
	man.free_pace(HOLD)
	man.sleep(6.0)
	for p: Person in (s.party as CubeParty).members():
		if p != man:
			p.die(&"smite")
	t.check(d.phase == CubeDirector.Phase.FIGHT and man.is_asleep(), "one man left, and he sleeps (phase %d)" % d.phase)
	var took := Rig.until(s, 60.0, func() -> bool: return d.phase == CubeDirector.Phase.PLAN)
	t.check(took >= 0.0, "the wave ends (%.1f s)" % took)
	Rig.done(s)


static func _himself(t) -> void:
	var s := _stage()
	var b: Person = s.b
	b.sleep(20.0)
	var took := Rig.until(s, 8.0, func() -> bool: return not b.is_asleep())
	t.check(took > 2.95 and took < 3.35, "the bearer frees himself in 3 s (%.2f)" % took)
	Rig.done(s)


static func _dies(t) -> void:
	var s := _stage()
	var b: Person = s.b
	var rule: CubeBearer = s.rule
	var inq: Person = s.inq
	var field: EnemyField = s.field
	var man: Person = s.others[0]
	t.check(b.health == man.health, "no tougher than a soldier")
	b.hurt_from(0.5, b.ground_pos + Vector2(1.0, 0.0))
	man.hurt_from(0.5, man.ground_pos + Vector2(1.0, 0.0))
	t.check(b.health == man.health and b.health < Person.HEALTH_SOLDIER, "the same blow takes the same")
	b.stand_up()
	inq.sleep(20.0)
	Rig.step(s, 1.0)
	t.check(field.kill(b, &"blow") and not b.is_alive(), "he falls to the same kill")
	t.check(rule.bearer() == null and rule.tags().is_empty() and not rule.in_light(inq), "the light dies with him")
	Rig.step(s, 6.0)
	t.check(inq.is_asleep(), "from then nobody is woken")
	Rig.done(s)


## Holds last their full time, and so does a marcher moved out of the light.
static func _holds_last(t) -> void:
	var s := _stage()
	var inq: Person = s.inq
	var man: Person = s.others[0]
	var third: Person = s.others[1]
	man.ground_pos = s.at + Vector2(0.0, 2.0)
	third.ground_pos = s.at + Vector2(0.0, -2.0)
	inq.whisper(inq.ground_pos, 10.0)
	man.compel(man.ground_pos, 10.0, Person.WILL_FIRM, Color.WHITE)
	third.stun(10.0)
	Rig.step(s, 5.0)
	t.check(inq.mind == Person.Mind.WHISPERED, "a whisper holds (mind %d)" % inq.mind)
	t.check(man.mind == Person.Mind.COMPELLED, "a compulsion holds (mind %d)" % man.mind)
	t.check(third.wait > 4.0, "a stun holds (%.1f left)" % third.wait)
	Rig.done(s)
	s = _stage()
	inq = s.inq
	inq.sleep(20.0)
	Rig.step(s, 1.0)
	inq.ground_pos = s.at + Vector2(5.0, 0.0)
	Rig.step(s, 5.0)
	t.check(inq.is_asleep(), "moved out of the light, he sleeps on")
	inq.ground_pos = s.at + Vector2(3.0, 0.0)
	var took := Rig.until(s, 8.0, func() -> bool: return not inq.is_asleep())
	t.check(took > 1.95 and took < 2.35, "back in it, a whole new count (%.2f)" % took)
	Rig.done(s)


## A fright laid afresh starts its count again (ruling).
static func _counts_restart(t) -> void:
	var s := _stage()
	var inq: Person = s.inq
	for i in 5:
		_frighten(inq)
		Rig.step(s, 1.0)
	t.check(inq.mind == Person.Mind.PANIC, "frightened afresh every second, he never comes to (mind %d)" % inq.mind)
	var took := Rig.until(s, 8.0, func() -> bool: return inq.mind != Person.Mind.PANIC)
	t.check(took > 0.8 and took < 1.35, "left alone, the last count runs out (%.2f)" % took)
	Rig.done(s)


static func _freed(t) -> void:
	var s := _stage()
	var b: Person = s.b
	var rule: CubeBearer = s.rule
	var inq: Person = s.inq
	inq.sleep(20.0)
	Rig.step(s, 1.0)
	(s.field as EnemyField).remove(b)
	(s.crowd as Crowd).soldiers.erase(b)
	b.free()
	var log := FreedLog.new()
	OS.add_logger(log)
	Rig.step(s, 6.0)
	OS.remove_logger(log)
	t.check(log.n == 0, "freed: no engine complaint (%d %s)" % [log.n, log.first])
	t.check(rule.bearer() == null and rule.tags().is_empty() and inq.is_asleep(), "freed in the middle of a count: no light, no tag")
	Rig.done(s)


static func _only_marchers(t) -> void:
	var s := _stage()
	var d: CubeDirector = s.d
	var b: Person = s.b
	var seated := d.believers.seated()
	t.check(not seated.is_empty(), "believers are seated")
	var friend: Person = seated[0]
	b.ground_pos = friend.ground_pos + Vector2(3.0, 0.0)
	friend.sleep(20.0)
	var rule: CubeBearer = s.rule
	for i in 50:
		rule.step(0.1)  # the rule alone: the believers' own orders are not under test
	t.check(rule.in_light(friend) and friend.is_asleep(), "a believer in the light sleeps on")
	Rig.done(s)


static func _seen(t) -> void:
	var s := _stage()
	var d: CubeDirector = s.d
	var rule: CubeBearer = s.rule
	var tags := d.tags().filter(func(g: MapTag) -> bool: return g.label == CubeBearer.TAG)
	t.check(tags.size() == 1 and tags[0].who == s.b and tags[0].edge, "he is tagged, with an edge arrow")
	t.check((s.banners as Array).count(CubeBearer.WORDS) == 1, "the light is explained at its wave: %s" % [s.banners])
	d.phase = CubeDirector.Phase.LOST
	t.check(rule.tags().is_empty() and rule.shown() == null, "a rite lost mid-wave shows no light")
	Rig.done(s)
