extends RefCounted
## Grief Task 2: a person is lent to one voice at a time, a mission's named people can be told apart, and a mourner is drawn
## kneeling on one spot while the rules have him where he really is.

const TT := preload("res://tests/test_town_talk.gd")


static func run(t) -> void:
	_one_owner(t)
	_named(t)
	_bystander(t)
	_covers(t)
	_kneels_on_one_spot(t)
	_walks_back(t)
	_elbow_room(t)
	_lets_go_at_once(t)
	_after_the_crowd(t)
	_powers_count_the_true_place(t)
	_and_on_the_way_back(t)


static func _one_owner(t) -> void:
	var w := TT._town()
	var talk: TownTalk = w[2]
	var p: Person = w[3][0]
	var id := p.get_instance_id()
	var heard: Array = []
	# (no lambda may capture a person: it holds the list of what was heard alone)
	talk.taken_over.connect(func(who: int, from: StringName) -> void: heard.append([who, from]))
	t.check(talk.lent_to(id) == &"", "nobody has him")
	talk.lend(p, &"grief")
	t.check(talk.lent_to(id) == &"grief" and heard.is_empty(), "grief has him, and nobody lost him")
	talk.lend(p, &"grief")
	t.check(heard.is_empty(), "the same voice asking again takes him from nobody")
	talk.lend(p, &"mission")
	t.check(heard == [[id, &"grief"]] and talk.lent_to(id) == &"mission", "the mission takes him from grief, once: %s" % str(heard))
	talk.take_back(id, &"grief")
	t.check(talk.lent_to(id) == &"mission" and not talk._available(p), "grief cannot give back whom it no longer has")
	talk.take_back(id, &"mission")
	t.check(talk.lent_to(id) == &"" and talk._available(p), "the mission gives him back")
	TT._run(talk, 3.0)
	t.check(TT._of(talk, p) != null, "and the next search finds him again")
	TT._end(w)


static func _named(t) -> void:
	var w := TT._town(4, 0.4)
	var crowd: Crowd = w[1]
	var p: Array = w[3]
	var mission := MissionTalk.new()
	var one: int = (p[0] as Person).get_instance_id()
	var freed: int = (p[3] as Person).get_instance_id()
	t.check(not mission.is_named(one), "no casts: nobody is named")
	var cast := TalkCast.new()
	cast.put(&"hesta", p[0])
	cast.put(&"crowd", p[1])
	cast.put(&"crowd", p[2])
	cast.put(&"accuser", p[3])
	mission._casts[0] = cast
	mission._named = null  # as a reading of the casts does
	t.check(mission.is_named(one), "alone in a role: named")
	t.check(not mission.is_named((p[1] as Person).get_instance_id()) and not mission.is_named((p[2] as Person).get_instance_id()),
		"two in a role: neither")
	crowd.citizens.erase(p[3])
	(p[3] as Person).free()
	t.check(not mission.is_named(freed), "a freed one is not named")
	mission.free()
	TT._end(w)


static func _bystander(t) -> void:
	var w := TT._town(2, 0.4)
	var talk: TownTalk = w[2]
	var p: Person = w[3][0]
	var other: Person = w[3][1]
	var mission := MissionTalk.new().setup(talk, w[1], 5)
	t.check(mission._bystander(p.ground_pos, {}) == p, "the nearest stands by")
	talk.lend(p, &"grief")
	t.check(mission._bystander(p.ground_pos, {}) == other, "but not one grief holds")
	mission.leave_town()
	mission.free()
	TT._end(w)


## What he is shown doing (a place in PeopleArt.ANIMS), and at which frame.
static func _anim(p: Person) -> int:
	return (p._sprite_pose_code() >> 2) & 31


static func _kneels_on_one_spot(t) -> void:
	var w := TT._town(1)
	var p: Person = w[3][0]
	var pray := PeopleArt.ANIMS.find(&"pray")
	var at := p.ground_pos
	var spot := Iso.ground_to_screen(at)
	var drawn := p.rng.state
	t.check(not p.kept, "nobody is kept")
	p.act_on(pray)
	p.ground_pos = at + Vector2(0.5, 0.0)
	var truly := p.ground_pos
	p._lead = Vector2(4.0, 2.0)  # his picture still lags behind the steps he took
	p.lag = p._lead
	p.elbow_gaze = PeopleArt.Facing.SW
	p._stride = false
	p.keep_at(at, PeopleArt.Facing.NE)
	t.check(p.kept and p.foot_px().distance_to(spot) <= 1.0, "drawn with his feet on the spot (%s, %s)" % [p.foot_px(), spot])
	t.check(p.position.distance_to(spot + Vector2(0.0, roundf(p.sort_bias))) <= 1.0, "and the node is there")
	t.check(p.ground_pos == truly, "the rules have him where he was")
	t.check(p.seen_ground().distance_to(at) < 0.05, "what follows the picture follows it")
	t.check(not p.elbow_moving and p.elbow_to == p.elbow, "he takes no step")
	t.check(p.drawn_facing() == PeopleArt.Facing.NE, "turned to the place")
	p._life_t += 5.0  # long on his knees
	p._stride = true
	p._still_t = 0.0
	p.walk_anim_until = p._life_t + 1.0
	t.check(_anim(p) == pray, "kneeling, though his true self shuffles (%d)" % _anim(p))
	p._design()
	var last: int = p._design_info[4][pray * 4 + PeopleArt.Facing.NE] - 1
	t.check(last > 0 and p._sprite_pose_code() >> 7 == last, "and held on his knees: a shuffle does not begin it again (%d of %d)" % [p._sprite_pose_code() >> 7, last])
	t.check(p.drawn_facing() == PeopleArt.Facing.NE, "still turned there")
	p.let_go()
	t.check(not p.kept and p.elbow_face < 0, "let go")
	t.check(p.rng.state == drawn, "none of it draws a number of his")
	TT._end(w)


## Who covers one on their knees: by the feet of the one in front, so many px beside and below theirs.
static func _covers(t) -> void:
	var w := TT._town(1)
	var front: Person = w[3][0]
	var feet := front.foot_px()
	for one: Array in [[Vector2(0.0, 0.0), true], [Vector2(0.0, 8.0), true], [Vector2(0.0, 14.0), false], [Vector2(9.0, 0.0), false],
			[Vector2(0.0, -1.0), false]]:
		t.check(Grief.covers(front, feet - one[0]) == one[1], "in front by %s: covers %s" % [one[0], one[1]])
	TT._end(w)


static func _walks_back(t) -> void:
	var w := TT._town(1)
	var p: Person = w[3][0]
	var at := p.ground_pos
	p.let_go()
	t.check(p.elbow == Vector2.ZERO and not p.elbow_moving and p.elbow_left < 0.0, "one who is not kept is left as he was")
	p.ground_pos = at + Vector2(0.7, 0.0)
	p.keep_at(at, PeopleArt.Facing.NW)
	var far := p.elbow.length()
	p.let_go()
	t.check(p.elbow_to == Vector2.ZERO and p.elbow_moving and p.elbow.length() == far, "he sets off to his true place")
	t.check(is_equal_approx(p.elbow_speed, ElbowRoom.over(-p.elbow, ElbowRoom.STEP)), "at a walker's pace (%f)" % p.elbow_speed)
	var most := 0.0
	for i in 180:
		var was := p.foot_px()
		if p.elbow_moving:
			ElbowRoom.glide(p, 1.0 / 60.0)
		most = maxf(most, was.distance_to(p.foot_px()))
	t.check(far > 20.0 and p.elbow == Vector2.ZERO, "and gets there (%f px)" % far)
	t.check(most <= 2.0, "walking, not jumping (%f px at once)" % most)
	# In the game elbow room looks at him as he goes: it must not leave him where he knelt.
	p._still_t = 5.0  # he stands about
	var room := ElbowRoom.new().setup(w[1])
	p.keep_at(at, PeopleArt.Facing.NW)
	p.let_go()
	for i in 30:
		room.step(0.2)
	t.check(p.elbow == Vector2.ZERO, "elbow room lets him walk all the way (%s)" % p.elbow)
	room.free()
	TT._end(w)


static func _elbow_room(t) -> void:
	var w := TT._town(2, 0.0)
	var p: Person = w[3][0]
	var other: Person = w[3][1]
	var room := ElbowRoom.new().setup(w[1])
	p._still_t = 0.1  # the later comer: left to elbow room he would be the one to move
	other._still_t = 5.0
	p.keep_at(other.ground_pos, PeopleArt.Facing.NE)
	p.elbow_face = PeopleArt.Facing.NE
	var was := p.elbow
	room.step(0.2)
	t.check(p.elbow == was and p.elbow_to == was and p.elbow_face == PeopleArt.Facing.NE, "elbow room leaves a kept one as he is (%s)" % p.elbow)
	# Kept after the room has gathered him, before he looks about him.
	p.let_go()
	p.elbow = Vector2.ZERO
	p.elbow_to = Vector2.ZERO
	p.elbow_moving = false
	room._gather()
	p.keep_at(other.ground_pos, PeopleArt.Facing.NE)
	room._look(room._who.find(p))
	t.check(p.elbow == Vector2.ZERO and not p.elbow_moving and p.elbow_face == PeopleArt.Facing.NE, "also one kept since it last gathered (%s)" % p.elbow)
	# Off the screen nobody is drawn aside, but a kept one is not moved for that.
	p._seen = false
	p.ground_pos += Vector2(0.5, 0.0)
	p.keep_at(other.ground_pos, PeopleArt.Facing.NE)
	was = p.elbow
	room._gather()
	t.check(p.elbow == was and was != Vector2.ZERO, "nor out of sight (%s)" % p.elbow)
	# Let go after the room has gathered them as kept, before they look about them: they still come home.
	p._seen = true
	p.let_go()
	p.elbow = Vector2.ZERO
	p.elbow_to = Vector2.ZERO
	p.elbow_moving = false
	p.keep_at(p.ground_pos + Vector2(0.6, 0.0), PeopleArt.Facing.SE)
	room._gather()
	p.let_go()
	room._look(room._who.find(p))
	t.check(p.elbow_moving and p.elbow_to == Vector2.ZERO, "let go between: on the way home (%s to %s)" % [p.elbow, p.elbow_to])
	# And others mind a kept one, whenever the two came.
	p.keep_at(other.ground_pos, PeopleArt.Facing.SE)
	other.elbow = Vector2.ZERO
	other.elbow_to = Vector2.ZERO
	other.elbow_left = -1.0
	other._seen = true
	room.step(0.2)
	t.check(other.elbow_to != Vector2.ZERO, "others make room beside a kept one (%s)" % other.elbow_to)
	room.free()
	TT._end(w)


## A body must lie, and a flight or a fall start, where the rules have them.
static func _lets_go_at_once(t) -> void:
	for how: String in ["dead", "thrown", "knocked down", "getting up", "frozen"]:
		var w := TT._town(1)
		var p: Person = w[3][0]
		var at := p.ground_pos
		p.ground_pos = at + Vector2(0.7, 0.0)
		p.keep_at(at, PeopleArt.Facing.NW)
		match how:
			"dead":
				p.state = DummyEnemy.State.DEAD
			"thrown":
				p.state = DummyEnemy.State.KNOCKBACK
			"knocked down":
				p._down_left = 1.0
			"getting up":
				p._getup_left = 1.0
			"frozen":
				p._frozen = 1.0
		p.let_go()
		t.check(p.elbow == Vector2.ZERO and p.elbow_to == Vector2.ZERO and not p.elbow_moving, "%s: no step home, they are there" % how)
		t.check(p.foot_px().distance_to(Iso.ground_to_screen(p.ground_pos)) <= 1.0, "%s: drawn where the rules have them" % how)
		TT._end(w)


## Grief stands after the crowd in the tree: kept again after the crowd's step, they never leave the spot.
static func _after_the_crowd(t) -> void:
	var w := TT._town(1)
	var p: Person = w[3][0]
	var at := p.ground_pos
	var spot := Iso.ground_to_screen(at)
	p._goal = at + Vector2(3.0, 0.0)
	p._target = p._goal
	var most := 0.0
	for i in 8:
		p.frame(1.0 / 30.0)
		p.keep_at(at, PeopleArt.Facing.NE)
		most = maxf(most, p.foot_px().distance_to(spot))
	t.check(p.ground_pos != at and most <= 1.0, "kept through %d frames of walking (%f px off)" % [8, most])
	TT._end(w)


## A power that picks people counts one who kneels where the rules have them; everybody else where they are seen.
static func _powers_count_the_true_place(t) -> void:
	var w := TT._town(2)
	var crowd: Crowd = w[1]
	var a: Person = w[3][0]
	var b: Person = w[3][1]
	var press: Vector2 = w[4] + Vector2(0.0, 2.0)
	TT._stand(a, press + Vector2(-0.5, 0.0))  # truly farther from the press than `b`, drawn nearer than `b`
	TT._stand(b, press + Vector2(0.4, 0.0))
	var drawn := press + Vector2(0.3, 0.0)
	for kneels: bool in [true, false]:
		if kneels:
			a.keep_at(drawn, PeopleArt.Facing.SE)
		else:
			a.let_go()
			var room := ElbowRoom.new()  # on their knees no more, and given a place aside by elbow room
			room._send(a, Iso.ground_to_screen(drawn) - Iso.ground_to_screen(a.ground_pos), INF)
			room.free()
		t.check(a.seen_ground().distance_to(drawn) < 0.05, "drawn 0.8 from where they are")
		var want := b if kneels else a
		var how := "one who kneels at the true place" if kneels else "one only drawn aside by sight"
		_picks(t, crowd, press, want, how)
	TT._end(w)


## Every power that picks one person near `press` takes `want`, of the two who stand there.
static func _picks(t, crowd: Crowd, press: Vector2, want: Person, how: String) -> void:
	var near := DominionParts.near(crowd._field, press, 0.6)
	t.check(near.size() == 2 and near[0] == want, "near(): %s" % how)
	t.check(MindWhisperFx.pick(crowd._field, press) == want, "Mind Whisper's pick: %s" % how)
	t.check(MindWhisperFx.foe_at(crowd._field, press) == want, "Mind Whisper's foe: %s" % how)
	t.check(BoundFx.nearest(crowd._field, press, BoundFx.PICK_R) == want, "Bound in Law: %s" % how)
	t.check(EmberFx.pick_person(crowd._field, press) == want, "Ember: %s" % how)


## Up from his knees and on the way back he is still counted at his true place, until he is home or elbow room gives him a
## place of its own.
static func _and_on_the_way_back(t) -> void:
	var w := TT._town(2)
	var crowd: Crowd = w[1]
	var a: Person = w[3][0]
	var b: Person = w[3][1]
	var press: Vector2 = w[4] + Vector2(0.0, 2.0)
	TT._stand(a, press + Vector2(-0.5, 0.0))  # truly farther from the press than `b`, drawn nearer until almost home
	TT._stand(b, press + Vector2(0.4, 0.0))
	var room := ElbowRoom.new().setup(crowd)
	a.keep_at(press + Vector2(0.3, 0.0), PeopleArt.Facing.SE)
	var far := a.elbow.length()
	a.let_go()
	t.check(a.homeward, "let go a step off: on the way back")
	_picks(t, crowd, press, b, "at once")
	while a.elbow.length() > far * 0.5:
		ElbowRoom.glide(a, 1.0 / 60.0)
	_picks(t, crowd, press, b, "half way")
	# Frozen half way, and elbow room looks at him before his own step does: held where he is, he is given no place.
	a._frozen = 1.0
	room._gather()
	room._look(room._who.find(a))
	ElbowRoom.glide(a, 1.0 / 60.0)
	t.check(not a.elbow_moving and a.elbow.length() > 0.0 and a.homeward, "stopped half way, he keeps the mark (%s)" % a.elbow)
	_picks(t, crowd, press, b, "frozen half way")
	a._frozen = 0.0
	for i in 5:
		room.step(0.2)
	_picks(t, crowd, press, b, "after the freeze, half way")
	# Sent home by elbow room: that is the same way back, not a place of its own.
	room._send(a, Vector2.ZERO, 20.0)
	t.check(a.homeward and a.elbow_moving, "sent home by elbow room: still on the way back")
	var steps := 0
	while a.elbow_moving and steps < 600:
		ElbowRoom.glide(a, 1.0 / 60.0)
		steps += 1
	t.check(a.elbow == Vector2.ZERO and not a.homeward, "home: the mark is off")
	# A place of elbow room's own: picked by sight, as everybody is.
	a.keep_at(press + Vector2(0.3, 0.0), PeopleArt.Facing.SE)
	a.let_go()
	room._send(a, Iso.ground_to_screen(press) - Iso.ground_to_screen(a.ground_pos), INF)
	t.check(not a.homeward, "given a place: the mark is off")
	_picks(t, crowd, press, a, "given a place by elbow room")
	# Kneeling again, the mark of an old way back is gone.
	a.keep_at(press, PeopleArt.Facing.SE)
	a.let_go()
	a.keep_at(press, PeopleArt.Facing.SE)
	t.check(a.kept and not a.homeward, "on their knees again")
	# One who is let go on the spot, or lies where they are, has no way to go.
	a.keep_at(a.ground_pos, PeopleArt.Facing.SE)
	a.let_go()
	t.check(not a.homeward, "nothing to walk: no mark")
	a.keep_at(press, PeopleArt.Facing.SE)
	a._down_left = 1.0
	a.let_go()
	t.check(not a.homeward, "knocked down off their knees: there already")
	room.free()
	TT._end(w)
