extends RefCounted
## Grief Task 3: who mourns, the cry, the weeping and the rest of the night -- and that nothing of the rules changes.

const TT := preload("res://tests/test_town_talk.gd")
const GG := preload("res://tests/test_grief_ground.gd")


static func run(t) -> void:
	for one: Callable in [_family_cries, _friend_cries, _nobody, _not_mourners, _filter, _named, _weeps, _twin, _weeping_ends,
			_once, _late, _mission_takes, _many, _child_dies, _child_mourns, _later_talk, _hush, _freed, _evacuation, _option_off,
			_loud_waits, _comfort, _names,
			_second_line, _child_meanwhile, _grown_meanwhile, _children_near, _evacuation_marks, _cry_leaves, _doom_slices, _chats,
			_all_let_go, _freed_lent,
			_comforter_mourns, _cry_first, _comforter_dies, _freed_crier, _one_return, _turns,
			_hidden, _waits_for_the_open, _seen_crier, _comfort_from_behind,
			_child_first, _silenced, _faces, _only_the_free_first,
			_kneels_where_drawn, _drawn_place_seen, _covered_waits,
			_down_covers_nobody, _one_question_a_step, _comforter_where_drawn]:
		Settings.live_talk = true
		one.call(t)
	Settings.live_talk = true
	TownTalk.open_all = false


## A town of `count` calm people side by side and everybody else indoors, no two of them family, friend or neighbour.
static func _town(count := 3, apart := 0.8) -> Dictionary:
	var base := TT._town(count, apart)
	var made: Array = base[0]
	var crowd: Crowd = base[1]
	var talk: TownTalk = base[2]
	var i := 0
	for p in crowd.citizens:
		p.profile.family = -1
		p.profile.work = Vector2.INF
		p.profile.home = Vector2(1000.0 + 100.0 * i, 0.0)
		p.sick_left = 0.0
		p.stay_left = 30.0
		i += 1
	var mission := MissionTalk.new().setup(talk, crowd, 5)
	var grief := Grief.new().setup(talk, crowd, talk._memory, mission, 5)
	var field: EnemyField = made[3]
	grief.attach(field)
	grief.comfort_chance = 0.0
	grief._env = null  # open ground: the market's stalls hide nobody here, a test that wants a house builds its own
	var died: Array = []
	grief.died.connect(func(at: Vector2) -> void: died.append(at))
	return {"base": base, "crowd": crowd, "talk": talk, "people": base[3], "at": base[4], "mission": mission, "grief": grief,
		"field": field, "died": died}


static func _end(w: Dictionary) -> void:
	var grief: Grief = w.grief
	var mission: MissionTalk = w.mission
	grief.leave_town()
	grief.free()
	mission.leave_town()
	mission.free()
	TT._end(w.base)


static func _kin(people: Array, family := 7) -> void:
	for p: Person in people:
		p.profile.family = family


static func _kill(w: Dictionary, p: Person, kind := &"smite") -> void:
	(w.field as EnemyField).kill(p, kind)


static func _run(w: Dictionary, seconds: float) -> void:
	for i in ceili(seconds / 0.05):
		(w.grief as Grief).step(0.05)


static func _pray() -> int:
	return PeopleArt.ANIMS.find(&"pray")


static func _busy(p: Person) -> void:
	p.mind = Person.Mind.FLEE
	p._goal = p.ground_pos + Vector2(5.0, 0.0)


static func _rest(p: Person, stay := 30.0) -> void:
	p.mind = Person.Mind.CALM
	p._goal = Vector2.INF
	p.stay_left = stay


static func _is_cry(line: String, name: String) -> bool:
	return GriefText.CRY.any(func(row: Dictionary) -> bool: return GriefText.named(row.line, name) == line)


static func _family_cries(t) -> void:
	var w := _town(3, 1.0)
	var grief: Grief = w.grief
	var p: Array = w.people
	_kin(p)
	_busy(p[1])
	_busy(p[2])
	var name := grief.name_of(p[0])
	_kill(w, p[0])
	t.check(grief.loud == null, "nothing in the frame of the death")
	_run(w, 1.0)
	t.check(grief.loud != null and grief.loud.speaker() == p[1], "the nearest of the family cries within a second")
	t.check(grief.loud != null and _is_cry(grief.loud.text(), name) and grief.loud.text().to_lower().contains(name.to_lower()),
		"a cry with the name: %s" % ("" if grief.loud == null else grief.loud.text()))
	t.check(grief.loud.mark == &"tear" and grief.loud.mood == &"sorrow" and grief.loud.topic == &"grief", "in sorrow, with a tear")
	t.check(grief.cries == 1 and grief.spoken == 1 and grief.mourned == 1, "one cry, one death mourned")
	t.check(grief.lost(p[2].get_instance_id()).tie == &"family" and grief.lost(p[1].get_instance_id()).name == name, "both lost them")
	t.check(grief.marks.size() == 1 and grief.marks[0].people[0] == p[2] and grief.marks[0].lines.is_empty(), "the other has a mark")
	_run(w, 6.0)
	t.check(grief.loud == null and grief.marks.size() == 2 and grief.cries == 1, "the words over, two marks, one cry only")
	t.check((w.talk as TownTalk).lent_to(p[1].get_instance_id()) == &"", "the crier is given back")
	_end(w)


static func _friend_cries(t) -> void:
	for how: String in ["talked", "long ago", "work", "home"]:
		var w := _town(2)
		var grief: Grief = w.grief
		var talk: TownTalk = w.talk
		var a: Person = w.people[0]
		var b: Person = w.people[1]
		if how == "talked" or how == "long ago":
			TT._run(talk, 3.0)
			t.check(TT._of(talk, a) != null and TT._of(talk, a).people.has(b), "%s: they talk first" % how)
			talk.hush(a.get_instance_id())
			talk.lend(a, &"mission")  # no new talk between them
			TT._run(talk, 10.0 if how == "talked" else 40.0)
			talk.take_back(a.get_instance_id(), &"mission")
		elif how == "work":
			a.profile.work = Vector2(3.0, 3.0)
			b.profile.work = Vector2(3.0, 3.0)
		else:
			a.profile.home = Vector2(10.0, 10.0)
			b.profile.home = Vector2(12.0, 10.0)
		_kill(w, a)
		_run(w, 1.0)
		var tie: StringName = grief.lost(b.get_instance_id()).get("tie", &"")
		var want: StringName = {"talked": &"talk", "long ago": &"", "work": &"work", "home": &"home"}[how]
		t.check(tie == want and grief.cries == (0 if how == "long ago" else 1), "%s: tie %s, %d cries" % [how, tie, grief.cries])
		_end(w)


static func _nobody(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	_kill(w, w.people[0])
	_run(w, 2.0)
	t.check(grief.cries == 0 and grief.mourned == 0 and grief.marks.is_empty(), "nobody of theirs: no cry, no mark")
	t.check((w.died as Array).size() == 1 and grief.losses.size() == 1, "but the death is known")
	_end(w)


static func _not_mourners(t) -> void:
	for how: String in ["nothing", "a soldier", "tagged", "held by mission", "on duty", "indoors", "held by the god", "sick", "lent",
			"asleep", "dead", "parked", "fighting", "named"]:
		var w := _town(2)
		var grief: Grief = w.grief
		var b: Person = w.people[1]
		_kin(w.people)
		match how:
			"dead":
				b.state = DummyEnemy.State.DEAD
			"parked":
				b.parked = true
			"fighting":
				b.mind = Person.Mind.FIGHT
			"named":
				var cast := TalkCast.new()
				cast.put(&"hesta", b)
				(w.mission as MissionTalk)._casts[0] = cast
				(w.mission as MissionTalk)._named = null
			"a soldier":
				b.soldier = true
			"tagged":
				(w.talk as TownTalk)._tagged[b.get_instance_id()] = true
			"held by mission":
				(w.crowd as Crowd).mission_holds.append(func(_p: Person) -> bool: return true)
			"on duty":
				b.mind = Person.Mind.DUTY
			"indoors":
				b.inside = true
			"held by the god":
				b.mind = Person.Mind.WHISPERED
			"sick":
				b.sick_left = 5.0
			"lent":
				(w.talk as TownTalk).lend(b, &"mission")
			"asleep":
				b.mind = Person.Mind.ASLEEP
		_kill(w, w.people[0])
		_run(w, 2.0)
		var mourns := how == "nothing"
		t.check(grief.lost(b.get_instance_id()).is_empty() != mourns and grief.cries == (1 if mourns else 0), "%s: mourner %s" % [how, mourns])
		(w.crowd as Crowd).mission_holds.clear()
		_end(w)


static func _filter(t) -> void:
	for how: String in ["gone", "silent kind", "veiled", "hushed", "doom unseen", "doom seen", "soldier"]:
		var w := _town(2)
		var grief: Grief = w.grief
		var crowd: Crowd = w.crowd
		var a: Person = w.people[0]
		var b: Person = w.people[1]
		_kin(w.people)
		var kind := &"smite"
		match how:
			"gone":
				kind = &"gone"
			"silent kind":
				kind = Crowd.SILENT_KINDS[0]
			"veiled":
				crowd.veil(a.ground_pos, 3.0, 60.0)
			"hushed":
				crowd.hush(60.0)
			"doom unseen":
				kind = &"doom"
				b.inside = true
			"doom seen":
				kind = &"doom"
			"soldier":
				a.soldier = true
		_kill(w, a, kind)
		_run(w, 1.0)
		var seen := how == "doom seen"
		t.check(grief.cries == (1 if seen else 0) and (w.died as Array).size() == (1 if seen else 0) and grief.losses.size() == (1 if seen else 0),
			"%s: %d cries, %d deaths known" % [how, grief.cries, (w.died as Array).size()])
		_end(w)


static func _named(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	_kin(w.people)
	var cast := TalkCast.new()
	cast.put(&"hesta", w.people[0])
	(w.mission as MissionTalk)._casts[0] = cast
	(w.mission as MissionTalk)._named = null
	_kill(w, w.people[0])
	_run(w, 2.0)
	t.check(grief.cries == 0 and grief.marks.is_empty() and grief.lost(w.people[1].get_instance_id()).is_empty(),
		"a mission's own person is left to its scenes")
	t.check((w.died as Array).size() == 1, "but their death is known")
	_end(w)


## The first of a family of `count` dies; the others have run and then come to rest.
static func _mourning(count := 2, apart := 0.8) -> Dictionary:
	var w := _town(count, apart)
	_kin(w.people)
	for i in range(1, count):
		_busy(w.people[i])
	_kill(w, w.people[0])
	_run(w, 6.0)
	return w


static func _weeps(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_rest(b, 5.0)
	_run(w, 3.0)
	t.check(not b.kept and b.acting < 0 and grief.wept == 0, "5 seconds of a stay left: they do not kneel")
	_rest(b, 10.0)
	_run(w, 1.0)
	t.check(b.kept and b.acting == _pray() and grief.wept == 1, "10 seconds left: on their knees within a second")
	var dead: Vector2 = w.people[0].ground_pos
	t.check(b.elbow_face == Grief._toward(b.ground_pos, dead), "turned to the place")
	t.check((w.talk as TownTalk).lent_to(b.get_instance_id()) == &"grief", "and grief's")
	t.check(grief.loud != null and grief.loud.speaker() == b and not grief.loud.text().contains("{"),
		"the first line out loud: %s" % ("" if grief.loud == null else grief.loud.text()))
	t.check(not grief.marks.has(grief.loud), "and not a mark as well")
	_run(w, 12.0)
	t.check(b.kept and grief.loud == null and grief.marks.size() == 1 and grief.marks[0].lines.is_empty(), "the words over, the tear stays")
	_run(w, 9.0)
	t.check(not b.kept and b.acting < 0, "up after 20 seconds")
	_end(w)


## The same night in two towns, one with grief: after 30 seconds of the crowd's own life, nothing of the rules differs.
static func _twin(t) -> void:
	var states: Array = []
	var knelt := false
	for grieving: bool in [true, false]:
		var w := _town(3)
		var grief: Grief = w.grief
		var crowd: Crowd = w.crowd
		if not grieving:
			grief.leave_town()
		_kin(w.people)
		_kill(w, w.people[0])
		for i in [1, 2]:
			_rest(w.people[i], 12.0)
		for i in 300:
			Person.frame_no = i
			crowd.advance(0.1)
			crowd.step_people(0.1)
			grief.step(0.1)
			knelt = knelt or w.people[1].kept or w.people[2].kept
		var state: Array = [crowd._rng.state]
		for p in crowd.citizens:
			state.append([p.ground_pos, p._target, p.mind, p.anchor, p.stay_left, p.rng.state])
		states.append(state)
		Person.frame_no = -1
		_end(w)
	t.check(knelt, "somebody knelt in the town with grief")
	t.check(states[0] == states[1], "and nothing of the rules differs from the town without it")


static func _weeping_ends(t) -> void:
	for how: String in ["a goal", "frightened", "indoors", "dead", "thrown", "moved", "evacuation", "taken", "freed"]:
		var w := _mourning()
		var grief: Grief = w.grief
		var talk: TownTalk = w.talk
		var b: Person = w.people[1]
		var id := b.get_instance_id()
		_rest(b)
		_run(w, 1.0)
		t.check(b.kept and grief.loud != null, "%s: they kneel first" % how)
		match how:
			"a goal":
				b._goal = b.ground_pos + Vector2(4.0, 0.0)
			"frightened":
				b.mind = Person.Mind.PANIC
			"indoors":
				b.inside = true
			"dead":
				_kill(w, b)
				t.check(not b.kept and b.elbow == Vector2.ZERO, "dead: let go in the frame of the death")
			"thrown":
				b.state = DummyEnemy.State.KNOCKBACK
			"moved":
				b.ground_pos += Vector2(1.2, 0.0)
			"evacuation":
				(w.crowd as Crowd).alarms.stage = AlarmManager.Stage.EVACUATION
			"taken":
				b.act_on(PeopleArt.ANIMS.find(&"talk"))
				talk.lend(b, &"mission")
			"freed":
				(w.crowd as Crowd).citizens.erase(b)
				b.free()
		_run(w, 3.5)
		t.check(grief.loud == null or grief.loud.speaker() != null, "%s: no words of nobody's" % how)
		if how != "freed":
			t.check(not b.kept and b.acting != _pray(), "%s: up" % how)
			t.check(talk.lent_to(id) == (&"mission" if how == "taken" else &""), "%s: given back (%s)" % [how, talk.lent_to(id)])
		t.check(grief.marks.is_empty() and grief.loud == null, "%s: no mark, no words" % how)
		_end(w)


static func _once(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_rest(b)
	_run(w, 25.0)
	t.check(not b.kept and grief.wept == 1, "wept")
	_run(w, 10.0)
	t.check(not b.kept and grief.marks.is_empty() and grief.wept == 1, "and not again")
	_end(w)


static func _late(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_run(w, 85.0)
	t.check(grief.unwept == 1, "91 seconds with nowhere to weep")
	_rest(b)
	_run(w, 3.0)
	t.check(not b.kept and grief.wept == 0 and grief.unwept == 1 and grief.marks.is_empty(), "too late: never")
	_end(w)


static func _mission_takes(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var talk: TownTalk = w.talk
	var b: Person = w.people[1]
	_rest(b)
	_run(w, 1.0)
	var pose := PeopleArt.ANIMS.find(&"talk")
	talk.lend(b, &"mission")
	b.act_on(pose)  # as a scene does, after it has taken them
	t.check(not b.kept and b.acting == pose and grief.loud == null and grief.marks.is_empty(), "the scene's pose stays, no words of ours")
	_run(w, 3.5)
	t.check(b.acting == pose and talk.lent_to(b.get_instance_id()) == &"mission", "and stays the scene's")
	_end(w)


static func _many(t) -> void:
	var w := _town(60, 0.1)
	var grief: Grief = w.grief
	var crowd: Crowd = w.crowd
	var p: Array = w.people
	for i in 60:
		p[i].profile.family = i % 30
		if i >= 30:
			_busy(p[i])
	for i in 30:
		_kill(w, p[i])
	crowd.alarms.stage = AlarmManager.Stage.NORMAL
	var spent := 0
	var most_down := 0
	var most_waiting := 0
	for i in 600:
		if i == 140:
			t.check(grief.cries == 1, "thirty dead, one cry in six seconds (%d)" % grief.cries)
			for j in range(30, 60):
				_rest(p[j], 60.0)
		var was := Time.get_ticks_usec()
		grief.step(0.05)
		spent += Time.get_ticks_usec() - was
		var down := 0
		for j in range(30, 60):
			down += 1 if p[j].kept else 0
		most_down = maxi(most_down, down)
		most_waiting = maxi(most_waiting, grief.marks.size() - down)
	t.check(most_down == 4, "never more than four on their knees (%d)" % most_down)
	t.check(most_waiting <= 6, "at most six waiting marks (%d)" % most_waiting)
	t.check(grief.mourned == 30, "every death mourned (%d)" % grief.mourned)
	t.check(spent / 600.0 < 2000.0, "a step under 2 ms on average (%f us)" % (spent / 600.0))
	_end(w)


static func _child_dies(t) -> void:
	var w := _town(3)
	var grief: Grief = w.grief
	var talk: TownTalk = w.talk
	var child: Person = w.people[0]
	var b: Person = w.people[1]
	_kin([child, b])
	child.profile.role = CitizenProfile.Role.CHILD
	_kill(w, child)
	_run(w, 2.0)
	t.check((w.died as Array).size() == 1 and grief.cries == 0, "a child: the death is known, nobody cries out")
	t.check(b.kept and b.acting == _pray() and grief.loud == null, "a grown-up kneels")
	t.check(grief.marks.size() == 1 and grief.marks[0].lines.is_empty() and grief.silent(b.get_instance_id()), "a tear, no words")
	_run(w, 25.0)
	TownTalk.open_all = true
	TT._run(talk, 5.0)
	t.check(not b.kept and TT._of(talk, b) == null, "and they are in no talk for the night")
	TownTalk.open_all = false
	_end(w)


static func _child_mourns(t) -> void:
	var w := _town(3)
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	var child: Person = w.people[2]
	_kin(w.people)
	child.profile.role = CitizenProfile.Role.CHILD
	_busy(b)
	_kill(w, w.people[0])
	_run(w, 3.0)
	t.check(not child.kept, "a child waits for a grown-up of the family to weep")
	_rest(b)
	_run(w, 1.0)
	t.check(b.kept and child.kept and child.acting < 0, "then stands by on the spot, no pose")
	var scene: MissionTalk.Scene = null
	for s: MissionTalk.Scene in grief.marks:
		if s.people[0] == child:
			scene = s
	t.check(scene != null and scene.lines.is_empty() and scene.mark == &"tear", "a tear and no words")
	b._goal = b.ground_pos + Vector2(4.0, 0.0)
	_run(w, 0.2)
	t.check(not b.kept and not child.kept, "and no longer than that")
	_end(w)


static func _later_talk(t) -> void:
	for how: String in ["one", "both", "solo"]:
		var w := _town(3, 0.3)
		var grief: Grief = w.grief
		var talk: TownTalk = w.talk
		var p: Array = w.people
		var a: Person = p[1]
		var b: Person = p[2]
		_kin([p[0], a] if how != "both" else p)
		if how == "solo":
			b.inside = true
		var name := grief.name_of(p[0])
		_busy(a)
		if how == "both":
			_busy(b)
		_kill(w, p[0])
		_run(w, 7.0)  # the cry over, nobody on their knees
		_rest(a)
		if how == "both":
			_rest(b)
		a.stay_left = 1.0  # no kneeling: only talk
		b.stay_left = 1.0
		TownTalk.open_all = true
		var talks := 0
		var right := true
		for i in 1200:
			talk.step(0.05)
			for one: TownTalk.Talk in talk.talks:
				if not (one.people.has(a) or (how == "both" and one.people.has(b))):
					continue
				talks += 1
				var rows := GriefText.LATER.filter(func(row: Dictionary) -> bool:
					return row.lines.size() == one.lines.size() and GriefText.named(row.lines[0], name) == one.lines[0])
				right = right and one.topic == &"grief" and one.mark == &"tear" and one.mood == &"sorrow" and rows.size() == 1 \
					and not "".join(one.lines).contains("{") and (one.people[0] == a or one.people[0] == b)
				if rows.size() == 1:
					match how:
						"one":
							right = right and rows[0].get("kin") == &"one"
						"both":
							right = right and (rows[0].get("kin") == &"both" or one.people.size() < 2 or not one.people.has(a) or not one.people.has(b))
						"solo":
							right = right and rows[0].get("solo", false)
		t.check(talks > 0 and right, "%s: they speak of the dead or nothing, the mourner first (%d)" % [how, talks])
		TownTalk.open_all = false
		_end(w)


static func _hush(t) -> void:
	for far: float in [5.0, 7.0]:
		var w := _town(4, 0.4)
		var talk: TownTalk = w.talk
		var p: Array = w.people
		var at: Vector2 = w.at
		_kin([p[0], p[1]])
		TT._stand(p[2], at + Vector2(0.4 + far, 0.0))
		TT._stand(p[3], at + Vector2(0.4 + far + 0.4, 0.0))
		TownTalk.open_all = true
		TT._run(talk, 2.0)
		t.check(TT._of(talk, p[2]) != null, "%d units: the pair talks first" % int(far))
		_kill(w, p[0])
		_run(w, 2.0)
		t.check(p[1].kept, "%d units: the mourner kneels" % int(far))
		TT._run(talk, 0.3)
		t.check((TT._of(talk, p[2]) == null) == (far < 6.0), "%d units: a running talk" % int(far))
		talk.clear()
		TT._run(talk, 3.0)
		t.check((TT._of(talk, p[2]) == null) == (far < 6.0), "%d units: a new talk" % int(far))
		TownTalk.open_all = false
		_end(w)


static func _freed(t) -> void:
	for when: String in ["before the search", "while crying", "waiting", "kneeling", "comforting"]:
		for who: int in [1, 2]:
			var w := _town(3, 0.8)
			var grief: Grief = w.grief
			var crowd: Crowd = w.crowd
			var p: Array = w.people
			_kin([p[0], p[1]])
			grief.comfort_chance = 1.0
			if who == 2 and when != "comforting":
				_end(w)
				continue
			_busy(p[1])
			if when == "comforting":
				TT._stand(p[2], (p[1] as Person).ground_pos + Vector2(0.0, -0.8))  # behind: none comforts from in front
			_kill(w, p[0])
			if when != "before the search":
				_run(w, 1.0 if when == "while crying" else 6.0)
			if when == "kneeling" or when == "comforting":
				_rest(p[1])
				_run(w, 1.0)
			if when == "comforting":
				for i in 100:
					if grief.marks.any(func(s: MissionTalk.Scene) -> bool: return s.people.size() == 2):
						break
					grief.step(0.05)
				t.check(grief.marks.any(func(s: MissionTalk.Scene) -> bool: return s.people.size() == 2), "somebody comforts")
			var gone: Person = p[who]
			crowd.citizens.erase(gone)
			gone.free()
			_run(w, 6.0)
			var whole := true
			for s: MissionTalk.Scene in grief.marks:
				for one: Variant in s.people:
					whole = whole and is_instance_valid(one)
			t.check(whole, "%s freed %s: no mark keeps them" % ["mourner" if who == 1 else "comforter", when])
			grief.clear()
			_end(w)


static func _comfort(t) -> void:
	var w := _mourning(2)
	var grief: Grief = w.grief
	var talk: TownTalk = w.talk
	var b: Person = w.people[1]
	var c: Person = (w.crowd as Crowd).citizens[2]
	TT._stand(c, b.ground_pos + Vector2(-1.0, 0.0))
	grief.comfort_chance = 1.0
	_rest(b)
	var said: MissionTalk.Scene = null
	for i in 160:
		grief.step(0.05)
		for s: MissionTalk.Scene in grief.marks:
			if s.people.size() == 2 and said == null:
				said = s
				t.check(talk.lent_to(c.get_instance_id()) == &"grief", "the comforter is grief's for the while")
				t.check(s.speaker() == c and s.before() != "" and s.speaker_before() == b and s.mood_at(0) == &"sorrow",
					"they answer the mourner: %s" % s.text())
				t.check(grief.loud == null, "quietly")
	t.check(said != null, "somebody near answers")
	_run(w, 8.0)
	t.check(talk.lent_to(c.get_instance_id()) == &"" and not c.kept, "and is given back")
	_end(w)


static func _evacuation(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	_kin(w.people)
	(w.crowd as Crowd).alarms.stage = AlarmManager.Stage.EVACUATION
	_kill(w, w.people[0])
	_run(w, 3.0)
	t.check(grief.cries == 0 and grief.marks.is_empty() and grief.losses.is_empty() and not w.people[1].kept, "nothing begins")
	_end(w)


static func _option_off(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_rest(b)
	_run(w, 1.0)
	Settings.live_talk = false
	_run(w, 0.1)
	t.check(not b.kept and b.acting < 0 and grief.loud == null and grief.marks.is_empty(), "Town talk off: everybody stands")
	t.check((w.talk as TownTalk).lent_to(b.get_instance_id()) == &"", "and is given back")
	t.check(not grief.lost(b.get_instance_id()).is_empty(), "who lost whom stays known")
	_end(w)
	Settings.live_talk = true


static func _loud_waits(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var mission: MissionTalk = w.mission
	var b: Person = w.people[1]
	_kin(w.people)
	mission.loud = MissionTalk.Scene.new()
	_busy(b)
	_kill(w, w.people[0])
	_run(w, 1.0)
	t.check(grief.loud != null and grief.cries == 1, "a cry does not wait for the mission")
	_run(w, 5.0)
	_rest(b)
	_run(w, 3.0)
	t.check(b.kept and grief.loud == null, "a weeping line does")
	_run(w, 4.0)
	t.check(grief.loud == null and grief.marks.size() == 1 and not grief.marks[0].lines.is_empty(), "after 6 seconds it is in the mark")
	mission.loud = null
	_end(w)


static func _names(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var crowd: Crowd = w.crowd
	var i := 0
	for p in crowd.citizens:
		p.profile.family = i / 4
		i += 1
	var deal := func(g: Grief) -> Array:
		g.setup(w.talk, crowd, (w.talk as TownTalk)._memory, w.mission, 5)
		var out: Array = []
		for p in crowd.citizens:
			out.append(g.name_of(p))
		return out
	var first: Array = deal.call(grief)
	var alike := 0
	for j in range(0, first.size() - 3, 4):
		var four := {}
		for k in 4:
			four[first[j + k]] = true
		alike += 4 - four.size()
	t.check(alike == 0, "no two of one family alike (%d)" % alike)
	t.check(deal.call(grief) == first, "the same names for the same seed")
	_end(w)


## Only the rows `keep` accepts are left unsaid, so the next one picked is one of them.
static func _only(grief: Grief, table: Array, keep: Callable) -> void:
	for row: Dictionary in table:
		if not keep.call(row):
			grief._used[row] = true


static func _stands_by(w: Dictionary, b: Person) -> Person:
	var c: Person = (w.crowd as Crowd).citizens[5]
	TT._stand(c, b.ground_pos + Vector2(-1.0, 0.0))
	(w.grief as Grief).comfort_chance = 1.0
	return c


## Steps until `b`'s scene has `lines` lines; null if it never has.
static func _until_lines(w: Dictionary, b: Person, lines: int) -> MissionTalk.Scene:
	var grief: Grief = w.grief
	for i in 300:
		grief.step(0.05)
		for s: MissionTalk.Scene in grief.marks + ([] if grief.loud == null else [grief.loud]):
			if s.people[0] == b and s.lines.size() == lines:
				return s
	return null


static func _second_line(t) -> void:
	for how: String in ["stays", "freed", "taken"]:
		var w := _mourning()
		var grief: Grief = w.grief
		var talk: TownTalk = w.talk
		var b: Person = w.people[1]
		var c := _stands_by(w, b)
		var id := c.get_instance_id()
		_only(grief, GriefText.WEEP, func(row: Dictionary) -> bool: return row.lines.size() == 2)
		_rest(b)
		var s := _until_lines(w, b, 3)
		t.check(s != null and s.people.size() == 2 and talk.lent_to(id) == &"grief", "%s: the second line, and the comforter still ours" % how)
		if how == "freed":
			(w.crowd as Crowd).citizens.erase(c)
			c.free()
			grief.step(0.05)
		elif how == "taken":
			talk.lend(c, &"mission")
		if how != "stays":
			var clean := true
			for one: MissionTalk.Scene in grief.marks:
				clean = clean and one.people.size() == 1 and is_instance_valid(one.people[0])
			t.check(clean and s != null and s.people.size() == 1 and s.lines.is_empty(), "%s: gone from the scene at once" % how)
		else:
			_run(w, 6.0)
			t.check(talk.lent_to(id) == &"" and s != null and s.lines.is_empty() and s.people.size() == 1, "given back when it goes wordless")
		_end(w)


static func _child_meanwhile(t) -> void:
	for when: int in [1, 2]:
		var w := _mourning()
		var grief: Grief = w.grief
		var b: Person = w.people[1]
		var child: Person = w.people[2] if (w.people as Array).size() > 2 else (w.crowd as Crowd).citizens[2]
		TT._stand(child, b.ground_pos + Vector2(-0.8, 0.0))
		_kin([child])
		child.profile.role = CitizenProfile.Role.CHILD
		_stands_by(w, b)
		var name := "Zed"  # no name of the list, so no other can be taken for theirs
		grief._names[child.get_instance_id()] = name
		_only(grief, GriefText.COMFORT, func(row: Dictionary) -> bool: return row.line.contains("{name}"))
		_rest(b)
		t.check(_until_lines(w, b, when) != null and b.kept, "they weep, %d lines said" % when)
		_kill(w, child)
		var said := false
		var words := 0
		for i in 200:
			grief.step(0.05)
			for s: MissionTalk.Scene in grief.marks + ([] if grief.loud == null else [grief.loud]):
				if s.people[0] == b:
					words = maxi(words, s.lines.size()) if i > 0 else 0
					said = said or " ".join(s.lines).contains(name)
		t.check(not said and words == 0, "after %d: a child lost meanwhile: not named, no further word (%d lines)" % [when, words])
		t.check(b.kept and grief.marks.size() >= 1, "only the mark stays")
		_end(w)


static func _grown_meanwhile(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	var other: Person = (w.crowd as Crowd).citizens[2]
	TT._stand(other, b.ground_pos + Vector2(-0.8, 0.0))
	_kin([other])
	var first: String = grief.lost(b.get_instance_id()).name
	var second := "Zed"  # not the first one's name by chance
	grief._names[other.get_instance_id()] = second
	_stands_by(w, b)
	_only(grief, GriefText.COMFORT, func(row: Dictionary) -> bool: return row.line.contains("{name}"))
	_rest(b)
	t.check(_until_lines(w, b, 1) != null and b.kept, "they weep for %s" % first)
	_kill(w, other)
	var s := _until_lines(w, b, 2)
	t.check(s != null and s.lines[1].contains(first) and not s.lines[1].contains(second),
		"the comfort names the one knelt for: %s (not %s)" % ["" if s == null else s.lines[1], second])
	_end(w)


static func _children_near(t) -> void:
	var w := _town(3)
	var grief: Grief = w.grief
	var a: Person = w.people[0]
	var child: Person = w.people[1]
	var friend: Person = w.people[2]
	_kin([a, child])
	child.profile.role = CitizenProfile.Role.CHILD
	a.profile.work = Vector2(3.0, 3.0)
	friend.profile.work = Vector2(3.0, 3.0)
	_busy(friend)
	_kill(w, a)
	_run(w, 1.0)
	t.check(grief.lost(friend.get_instance_id()).get("tie", &"") == &"work" and grief.cries == 1 and grief.mourned == 1,
		"only a child of the family near: a friend cries")
	t.check(grief.lost(child.get_instance_id()).get("tie", &"") == &"family", "and the child mourns too")
	_end(w)


static func _evacuation_marks(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	t.check(grief.marks.size() == 1, "a mark while they wait")
	(w.crowd as Crowd).alarms.stage = AlarmManager.Stage.EVACUATION
	_run(w, 0.2)
	t.check(grief.marks.is_empty(), "no waiting marks in the evacuation")
	_end(w)


static func _cry_leaves(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var mission: MissionTalk = w.mission
	var b: Person = w.people[1]
	_kin(w.people)
	mission.loud = MissionTalk.Scene.new()
	_busy(b)
	_kill(w, w.people[0])
	_run(w, 1.0)
	_rest(b)
	_run(w, 1.0)
	t.check(b.kept and grief.loud != null, "they kneel while their own cry is on")
	_run(w, 3.5)
	t.check(b.kept and grief.loud == null and grief.marks.size() == 1 and grief.marks[0].lines.is_empty(),
		"the cry over: its line is not in the kneeling one's mark")
	mission.loud = null
	_end(w)


static func _doom_slices(t) -> void:
	var w := _town(30, 0.02)  # everybody near enough to see every doom
	var grief: Grief = w.grief
	for i in 20:
		_kill(w, w.people[i], &"doom")
	grief.step(0.05)
	t.check((w.died as Array).size() == 2, "two dooms judged in one step (%d)" % (w.died as Array).size())
	_run(w, 0.6)
	t.check((w.died as Array).size() == 20, "all in the next steps (%d)" % (w.died as Array).size())
	_end(w)


static func _chats(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var talk: TownTalk = w.talk
	var a: Person = w.people[0]
	var id := a.get_instance_id()
	TT._run(talk, 3.0)
	talk.hush(id)
	t.check(not talk._chats.is_empty(), "remembered while there is a grief")
	talk.lend(a, &"mission")
	TT._run(talk, 70.0)
	t.check(talk._chats.is_empty(), "what is old is dropped")
	talk.take_back(id, &"mission")
	grief.leave_town()
	TT._run(talk, 10.0)
	talk.hush(id)
	t.check(talk._chats.is_empty(), "without a grief nothing is written")
	_end(w)


## One kneeling and being answered, another crying: [world, mourner, comforter, crier].
static func _busy_night() -> Array:
	var w := _mourning()
	var b: Person = w.people[1]
	var c := _stands_by(w, b)
	_rest(b)
	_until_lines(w, b, 2)
	var crowd: Crowd = w.crowd
	var dead: Person = crowd.citizens[2]
	var crier: Person = crowd.citizens[3]
	TT._stand(dead, b.ground_pos + Vector2(20.0, 0.0))
	TT._stand(crier, b.ground_pos + Vector2(20.8, 0.0))
	_kin([dead, crier], 9)
	_busy(crier)
	_kill(w, dead)
	var grief: Grief = w.grief
	for i in 40:
		grief.step(0.05)
		if grief.loud != null and grief.loud.people[0] == crier:
			break
	return [w, b, c, crier]


static func _all_let_go(t) -> void:
	for how: String in ["clear", "leave_town"]:
		var night := _busy_night()
		var w: Dictionary = night[0]
		var grief: Grief = w.grief
		var talk: TownTalk = w.talk
		var b: Person = night[1]
		var c: Person = night[2]
		var crier: Person = night[3]
		t.check(b.kept and talk.lent_to(c.get_instance_id()) == &"grief" and grief.loud != null and grief.loud.people[0] == crier,
			"%s: one kneels, one answers, one cries" % how)
		if how == "clear":
			grief.clear()
		else:
			grief.leave_town()
		var free := true
		for p: Person in [b, c, crier]:
			free = free and not p.kept and p.acting < 0 and talk.lent_to(p.get_instance_id()) == &""
		t.check(free and grief.loud == null and grief.marks.is_empty(), "%s: nobody kept, posed or lent" % how)
		_end(w)


static func _freed_lent(t) -> void:
	for who: int in [1, 3]:
		var night := _busy_night()
		var w: Dictionary = night[0]
		var talk: TownTalk = w.talk
		var gone: Person = night[who]
		var id := gone.get_instance_id()
		(w.crowd as Crowd).citizens.erase(gone)
		gone.free()
		_run(w, 8.0)
		# The crier freed, the mourner still kneels and is ours; the mourner freed, nobody is.
		var want: Array = [] if who == 1 else [night[1].get_instance_id()]
		t.check(talk._lent.keys() == want, "%s freed: nobody left lent but who kneels (%d)" % ["mourner" if who == 1 else "crier", talk._lent.size()])
		_end(w)


## One kneeling and being answered: [world, mourner, comforter, the mourner's scene].
static func _answered() -> Array:
	var w := _mourning()
	var b: Person = w.people[1]
	var c := _stands_by(w, b)
	_rest(b)
	var s := _until_lines(w, b, 2)
	return [w, b, c, s]


static func _comforter_mourns(t) -> void:
	var night := _answered()
	var w: Dictionary = night[0]
	var c: Person = night[2]
	var s: MissionTalk.Scene = night[3]
	var grief: Grief = w.grief
	var talk: TownTalk = w.talk
	var id := c.get_instance_id()
	var dead: Person = (w.crowd as Crowd).citizens[2]
	TT._stand(dead, c.ground_pos + Vector2(0.8, 0.0))
	_kin([c, dead], 9)
	c.stay_left = 1.0  # they cry and do not kneel: at rest still, so nothing else would end their answering
	_kill(w, dead)
	grief.step(0.05)
	t.check(s != null and s.people.size() == 1, "one who loses somebody leaves the other's scene at once")
	var cried := false
	var ours := true
	for i in 100:
		grief.step(0.05)
		if grief.loud != null and grief.loud.people[0] == c:
			cried = true
			ours = ours and talk.lent_to(id) == &"grief" and grief.loud != s and not (s != null and s.people.has(c))
	t.check(cried and ours, "they cry, ours all the while and in no other scene")
	_end(w)


static func _cry_first(t) -> void:
	var w := _town(3)
	var grief: Grief = w.grief
	var p: Array = w.people
	_kin(p)
	_kill(w, p[0])
	(grief.losses[0] as Grief.Loss).due = 0.74
	_run(w, 0.7)
	t.check(not p[1].kept and not p[2].kept and grief.cries == 0, "nobody kneels before the cry")
	_run(w, 0.2)
	t.check(grief.cries == 1, "the cry is said (%d)" % grief.cries)
	_run(w, Grief.CRY_LATE - 0.9)
	t.check(p[1].kept and p[2].kept, "and they kneel soon after it")
	_end(w)


static func _comforter_dies(t) -> void:
	var night := _answered()
	var w: Dictionary = night[0]
	var s: MissionTalk.Scene = night[3]
	_kill(w, night[2])
	t.check(s != null and s.people.size() == 1 and s.lines.is_empty(), "a dead comforter is out of the scene in the same frame")
	_end(w)


static func _freed_crier(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_kin(w.people)
	_busy(b)
	_kill(w, w.people[0])
	_run(w, 1.0)
	t.check(grief.loud != null, "they cry")
	(w.crowd as Crowd).citizens.erase(b)
	b.free()
	grief._keep()
	t.check(grief.loud == null, "a freed crier's cry ends in the same frame")
	_run(w, 0.2)
	t.check((w.talk as TownTalk)._lent.is_empty(), "and nobody is left lent")
	_end(w)


## One still to weep and staying nowhere is asked in turns, at most 0.25 s apart; the dead and the mission's are dropped at once.
static func _turns(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_kin(w.people)
	b.stay_left = 0.0
	var asks := [0]
	(w.crowd as Crowd).mission_holds.append(func(_p: Person) -> bool:
		asks[0] += 1
		return false)
	_kill(w, w.people[0])
	_run(w, 8.0)
	t.check(grief.marks.size() == 1 and grief.cries == 1, "the cry over, one waits with a mark")
	asks[0] = 0
	_run(w, 1.0)
	t.check(asks[0] >= 4 and asks[0] <= 6, "asked in turns: %d times in a second" % asks[0])
	b.inside = true
	_run(w, 0.25)
	t.check(grief.marks.is_empty(), "indoors: no mark within 0.25 s")
	b.inside = false
	_run(w, 0.25)
	t.check(grief.marks.size() == 1, "out again: the mark back within 0.25 s")
	(w.talk as TownTalk).lend(b, &"mission")
	_run(w, 0.05)
	t.check(grief.marks.is_empty(), "a mission's: no mark from the next step")
	(w.talk as TownTalk).take_back(b.get_instance_id(), &"mission")
	_run(w, 0.25)
	b.stay_left = 30.0
	_run(w, Grief.FREE_FOR + 0.05)
	t.check(b.kept, "staying somewhere: on their knees as soon as ever")
	_end(w)


## A field with one house, 1.5 a side, its back corner at `corner`.
static func _house(corner: Vector2, kind := Structure.Kind.HOUSE, size := 1.5) -> EnvironmentField:
	var env := EnvironmentField.new()
	env.add_structure(Rect2(corner, Vector2(size, size)), 60.0, kind)
	return env


static func _hidden(t) -> void:
	var at := Vector2(10.6, 10.6)
	for kind: Structure.Kind in [Structure.Kind.HOUSE, Structure.Kind.TREE, Structure.Kind.MARKET_STALL, Structure.Kind.TOWER]:
		var env := _house(Vector2(11.0, 11.0), kind)
		t.check(Grief.hidden(at, env), "behind it (%d): hidden" % kind)
		t.check(not Grief.hidden(at + Vector2(-3.0, 3.0), env), "beside it (%d): seen" % kind)
		t.check(not Grief.hidden(Vector2(13.0, 13.0), env), "in front of it (%d): seen" % kind)
		t.check(not Grief.hidden(Vector2(11.5, 11.5), env), "in its footprint (%d): not asked of" % kind)
		env.structures()[0].destroyed = true
		t.check(not Grief.hidden(at, env), "it has fallen (%d): seen" % kind)
		env.clear()
		env.free()
	t.check(not Grief.hidden(at, null), "no town: seen")


static func _waits_for_the_open(t) -> void:
	for how: String in ["hidden", "open", "falls"]:
		var w := _town(2)
		var grief: Grief = w.grief
		var b: Person = w.people[1]
		_kin(w.people)
		var env := _house(b.ground_pos + (Vector2(-5.0, 5.0) if how == "open" else Vector2(0.4, 0.4)))
		grief._env = env
		_kill(w, w.people[0])
		if how == "open":
			_run(w, 3.0)
			t.check(b.kept, "an open stop: on their knees at once")
		else:
			_run(w, 10.0)
			t.check(not b.kept and grief.marks.size() == 1, "behind a house: still waiting after 10 s")
			if how == "falls":
				env.structures()[0].destroyed = true
				env.destroy_epoch += 1
				_run(w, 0.1)
				t.check(b.kept, "the house falls: on their knees at once")
			else:
				_run(w, Grief.WEEP_HIDDEN - 11.0)
				t.check(not b.kept, "still waiting just before %d s" % int(Grief.WEEP_HIDDEN))
				_run(w, 1.5)
				t.check(b.kept, "from then on anywhere")
		_end(w)
		env.clear()
		env.free()


static func _seen_crier(t) -> void:
	for hid: bool in [false, true]:
		var w := _town(3, 2.0)
		var grief: Grief = w.grief
		var p: Array = w.people
		_kin(p)
		_busy(p[1])
		_busy(p[2])
		var env := _house((p[1] as Person).ground_pos + (Vector2(0.3, 0.3) if hid else Vector2(-6.0, 6.0)), Structure.Kind.HOUSE, 0.8)
		grief._env = env
		_kill(w, p[0])
		_run(w, 1.0)
		t.check(grief.loud != null and grief.loud.speaker() == p[2 if hid else 1],
			"the one in sight cries" if hid else "both in sight: the nearest cries")
		_end(w)
		env.clear()
		env.free()


static func _comfort_from_behind(t) -> void:
	for one: Array in [[0.2, false, "none who would cover them"], [0.8, true, "one well in front covers nothing"],
			[-0.8, true, "one from behind"]]:
		var w := _mourning(2)
		var grief: Grief = w.grief
		var b: Person = w.people[1]
		var c: Person = (w.crowd as Crowd).citizens[2]
		TT._stand(c, b.ground_pos + Vector2(one[0], one[0]))
		grief.comfort_chance = 1.0
		_rest(b)
		var answered := false
		for i in 160:
			grief.step(0.05)
			answered = answered or (w.talk as TownTalk).lent_to(c.get_instance_id()) == &"grief"
		t.check(answered == one[1], one[2])
		_end(w)

	# Of two near, the nearer one in front is passed over for the one beside them.
	var two := _mourning(2)
	var grief: Grief = two.grief
	var b: Person = two.people[1]
	var front: Person = (two.crowd as Crowd).citizens[2]
	var beside: Person = (two.crowd as Crowd).citizens[3]
	TT._stand(front, b.ground_pos + Vector2(0.2, 0.2))
	TT._stand(beside, b.ground_pos + Vector2(0.6, -0.6))
	grief.comfort_chance = 1.0
	_rest(b)
	var scene := _until_lines(two, b, 2)
	t.check(scene != null and scene.people.size() == 2 and scene.people[1] == beside, "the one beside them answers, not the one in front")
	_end(two)


static func _one_return(t) -> void:
	var w := _town(2)
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	_kin(w.people)
	_busy(b)
	_kill(w, w.people[0])
	_run(w, 1.0)
	_rest(b)
	_run(w, 0.8)
	t.check(b.kept and grief.loud != null, "kneeling while their cry is on")
	b._goal = b.ground_pos + Vector2(4.0, 0.0)
	grief._keep()
	grief._end_cry()
	t.check(grief._returning.size() == 1, "one entry for one person on the way home (%d)" % grief._returning.size())
	_end(w)


## Whoever lost a child says nothing on their knees, also when a grown-up of the family died after it.
static func _child_first(t) -> void:
	var w := _town(3)
	var grief: Grief = w.grief
	var p: Array = w.people
	var child: Person = p[0]
	var b: Person = p[1]
	_kin(p)
	child.profile.role = CitizenProfile.Role.CHILD
	_busy(b)
	_busy(p[2])
	_kill(w, child)
	_run(w, 2.0)
	_kill(w, p[2])
	_run(w, 6.0)
	_rest(b)
	_run(w, 1.0)
	var words := 0
	for s: MissionTalk.Scene in grief.marks + ([] if grief.loud == null else [grief.loud]):
		words += s.lines.size()
	t.check(b.kept and words == 0 and grief.silent(b.get_instance_id()), "a child lost first: on their knees without a word (%d lines)" % words)
	_end(w)


## Nobody cries out where a power has silenced them, nor one the town's own shouts pass over; their weeping is not said out loud.
static func _silenced(t) -> void:
	for how: String in ["a place", "the town", "dreaded", "a shadow"]:
		var w := _town(3)
		var grief: Grief = w.grief
		var crowd: Crowd = w.crowd
		var p: Array = w.people
		var b: Person = p[1]
		_kin(p)
		_busy(b)
		p[2].inside = true
		if how == "a place":
			crowd.hush_at(b.ground_pos, 3.0, 60.0)
		_kill(w, p[0])
		if how == "the town":
			crowd.hush(60.0)
		elif how != "a place":
			b.statuses[&"dread" if how == "dreaded" else &"shadow"] = 60.0
		_run(w, 2.0)
		t.check(grief.cries == 0 and grief.loud == null and not grief.lost(b.get_instance_id()).is_empty(), "%s: no cry (%d)" % [how, grief.cries])
		if how == "a place" or how == "the town":
			_rest(b)
			_run(w, 1.0)
			t.check(b.kept and grief.loud == null and grief.marks.size() == 1 and not grief.marks[0].lines.is_empty(),
				"%s: they weep, the words only in the mark" % how)
		_busy(b)
		crowd._clock += 100.0
		b.statuses.clear()
		p[2].inside = false
		_run(w, 1.0)
		_kill(w, p[2])
		_run(w, 1.0)
		t.check(grief.cries == 1 and grief.loud != null, "%s over: a new death is cried for" % how)
		_end(w)


## One who kneels is drawn from the front, on the side of the death.
static func _faces(t) -> void:
	var from := Vector2(5.0, 5.0)
	for one: Array in [[Vector2(1.0, 0.0), PeopleArt.Facing.SE], [Vector2(0.0, -1.0), PeopleArt.Facing.SE],
			[Vector2(-1.0, 0.0), PeopleArt.Facing.SW], [Vector2(0.0, 1.0), PeopleArt.Facing.SW],
			[Vector2(-1.0, -1.0), PeopleArt.Facing.SE], [Vector2(1.0, 1.0), PeopleArt.Facing.SE]]:
		var face := Grief._toward(from, from + one[0])
		t.check(face == one[1], "a death %s of them: facing %d (%d)" % [one[0], one[1], face])


## A death whose only mourner is indoors or dead holds no second mourner of another back.
static func _only_the_free_first(t) -> void:
	for how: String in ["indoors", "dead"]:
		var w := _town(7, 0.3)
		var grief: Grief = w.grief
		var p: Array = w.people
		_kin([p[0], p[1], p[2]], 7)
		_kin([p[3], p[4]], 8)
		_kin([p[5], p[6]], 9)
		for i in [1, 2, 4, 6]:
			_busy(p[i])
		for i in [0, 3, 5]:
			_kill(w, p[i])
		_run(w, 8.0)
		t.check(grief.mourned == 3, "%s: three deaths mourned (%d)" % [how, grief.mourned])
		for i in [4, 6]:
			if how == "indoors":
				p[i].inside = true
			else:
				p[i].state = DummyEnemy.State.DEAD
		_rest(p[1])
		_rest(p[2])
		_run(w, 1.0)
		t.check(p[1].kept and p[2].kept, "%s: both mourners of the one death kneel" % how)
		_end(w)


## Elbow room draws two who share a place apart: one of them kneels where drawn, and drifts from where they truly were.
static func _kneels_where_drawn(t) -> void:
	var w := _mourning()
	var b: Person = w.people[1]
	b.elbow = Vector2(0.0, 9.0)
	b._sync_drawn()
	var was := b.foot_px()
	_rest(b)
	_run(w, 1.0)
	t.check(b.kept and b.foot_px().distance_to(was) <= 1.0, "they kneel where they are drawn (%s -> %s)" % [was, b.foot_px()])
	b.ground_pos += Vector2(-0.57, -0.57)  # 0.8 from where they were, 1.2 from where they are drawn
	b._sync_position()
	_run(w, 1.0)
	t.check(b.kept and b.foot_px().distance_to(was) <= 1.0, "a drift of less than DRIFT from the true place ends nothing")
	b.ground_pos += Vector2(-0.3, -0.3)
	b._sync_position()
	_run(w, 0.1)
	t.check(not b.kept, "a longer one does")
	_end(w)


## Hidden or not is asked of the place they are drawn at.
static func _drawn_place_seen(t) -> void:
	var w := _mourning()
	var grief: Grief = w.grief
	var b: Person = w.people[1]
	var env := _house(b.ground_pos + Vector2(0.3, 0.3), Structure.Kind.HOUSE, 0.8)
	grief._env = env
	b.elbow = Iso.ground_to_screen(Vector2(-6.0, 6.0))  # far more than elbow room does: clear of the house
	b._sync_drawn()
	_rest(b)
	_run(w, 1.0)
	t.check(b.kept, "behind a house in truth, drawn in the open: on their knees")
	_end(w)
	env.clear()
	env.free()


## Somebody standing in front counts as a building does; one who walks by does not.
static func _covered_waits(t) -> void:
	for how: String in ["walks off", "stays", "walks by"]:
		var w := _mourning()
		var b: Person = w.people[1]
		var c: Person = (w.crowd as Crowd).citizens[2]
		TT._stand(c, b.ground_pos + Vector2(0.2, 0.2))
		c.visible = true
		c._still_t = 0.0 if how == "walks by" else 5.0
		_rest(b, 90.0)
		_run(w, 2.0)
		if how == "walks by":
			t.check(b.kept, "one who only walks by holds nobody back")
		else:
			t.check(not b.kept, "%s: covered, they wait" % how)
		if how == "walks off":
			TT._stand(c, b.ground_pos + Vector2(5.0, 0.0))
			_run(w, 0.5)
			t.check(b.kept, "the other gone: on their knees")
		elif how == "stays":
			_run(w, Grief.WEEP_HIDDEN - 10.0)
			t.check(not b.kept, "still covered short of WEEP_HIDDEN")
			_run(w, 3.0)
			t.check(b.kept, "and after it they kneel anyway")
		_end(w)


## One knocked down covers nobody, though their feet are in front.
static func _down_covers_nobody(t) -> void:
	var w := _mourning()
	var b: Person = w.people[1]
	var c: Person = (w.crowd as Crowd).citizens[2]
	TT._stand(c, b.ground_pos + Vector2(0.2, 0.2))
	c.visible = true
	c._still_t = 5.0
	c._down_left = 30.0
	_rest(b)
	_run(w, 1.0)
	t.check(c.is_down() and b.kept, "one in front who is down holds nobody back")
	_end(w)


## Who is in front is asked for one mourner a step: of two ready together the second kneels a step later.
static func _one_question_a_step(t) -> void:
	var w := _mourning(3)
	var grief: Grief = w.grief
	var a: Person = w.people[1]
	var b: Person = w.people[2]
	_rest(a)
	_rest(b)
	var down := 0
	for i in 40:
		grief.step(0.05)
		down = int(a.kept) + int(b.kept)
		if down > 0:
			break
	t.check(down == 1, "one kneels in the step both are ready (%d)" % down)
	grief.step(0.05)
	t.check(a.kept and b.kept, "the other in the next")
	_end(w)


## A comforter is near, and in sight, where they are drawn.
static func _comforter_where_drawn(t) -> void:
	for drawn_near: bool in [true, false]:
		var w := _mourning()
		var grief: Grief = w.grief
		var b: Person = w.people[1]
		var c: Person = (w.crowd as Crowd).citizens[2]
		var off := Vector2(-Grief.COMFORT_REACH - 0.3, 0.0)  # just too far, or just near enough, in truth
		if not drawn_near:
			off.x += 0.6
		TT._stand(c, b.ground_pos + off)
		c.elbow = Iso.ground_to_screen(Vector2(0.6 if drawn_near else -0.6, 0.0))
		c._sync_drawn()
		grief.comfort_chance = 1.0
		_rest(b)
		var answered := false
		for i in 160:
			grief.step(0.05)
			answered = answered or (w.talk as TownTalk).lent_to(c.get_instance_id()) == &"grief"
		t.check(answered == drawn_near, "drawn %s reach: %s answer" % ["within" if drawn_near else "out of", "they" if drawn_near else "no"])
		_end(w)
