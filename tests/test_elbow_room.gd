extends RefCounted
## ElbowRoom: nobody is drawn on top of another, and nothing but the drawing knows.

const CM := preload("res://tests/test_clear_mind.gd")


static func run(t) -> void:
	_allowed(t)
	_one_spot(t)
	_walker_goes_round(t)
	_own_places(t)
	_open_ground(t)
	_alone(t)
	_nothing_changes(t)


static func _allowed(t) -> void:
	t.check(ElbowRoom.enabled, "elbow room is on")
	t.check(not ElbowRoom.allowed(PackedStringArray()), "none headless, so the references are as they were")
	t.check(ElbowRoom.allowed(PackedStringArray(["--elbow-room"])), "--elbow-room asks for it")
	t.check(not ElbowRoom.allowed(PackedStringArray(["--elbow-room", "--no-elbow-room"])), "--no-elbow-room refuses it")
	ElbowRoom.forced = true
	t.check(ElbowRoom.allowed(PackedStringArray()), "a test can force it")
	ElbowRoom.forced = false


## [made, crowd, room, people, at]: `count` citizens standing on one spot of the market, everybody else away.
static func _town(count: int) -> Array:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(TownLayout.MARKET_SQUARE.get_center())
	var people: Array = []
	for p: Person in crowd.citizens + crowd.soldiers:
		p.inside = people.size() >= count or p.soldier
		if not p.inside:
			_stand(p, at)
			people.append(p)
	return [made, crowd, ElbowRoom.new().setup(crowd), people, at]


static func _stand(p: Person, at: Vector2, still := 5.0) -> void:
	p.mind = Person.Mind.CALM
	p._goal = Vector2.INF
	p.ground_pos = at
	p._still_t = still
	p._sync_position()


static func _run(room: ElbowRoom, seconds: float) -> void:
	for i in ceili(seconds * ElbowRoom.HZ):
		room.step(1.0 / ElbowRoom.HZ)


static func _end(w: Array) -> void:
	w[2].free()
	CM._done(w[0])


## How near the two nearest of `people` are drawn, in bodies: 1 is clear of each other.
static func _nearest(people: Array) -> float:
	var best := INF
	for i in people.size():
		for j in i:
			best = minf(best, ((people[i].foot_px() - people[j].foot_px()) / ElbowRoom.BODY).length())
	return best


static func _one_spot(t) -> void:
	for count in [2, 4, 6]:
		var w := _town(count)
		var people: Array = w[3]
		t.check(_nearest(people) == 0.0, "%d on one spot" % count)
		_run(w[2], 3.0)
		t.check(_nearest(people) > 0.85, "%d are drawn beside each other (%.2f)" % [count, _nearest(people)])
		var stood := true
		var near := true
		for p: Person in people:
			stood = stood and p.ground_pos == w[4] and p.position == p.foot_px().round() + Vector2(0.0, roundf(p.sort_bias))
			near = near and (p.elbow / (ElbowRoom.BODY * ElbowRoom.REACH)).length() <= 1.001
		t.check(stood, "%d: they stand where they stood; only the picture moved" % count)
		t.check(near, "%d: nobody is drawn far from where he stands" % count)
		var before := people.map(func(p: Person) -> Vector2: return p.elbow)
		_run(w[2], 3.0)
		t.check(before == people.map(func(p: Person) -> Vector2: return p.elbow), "%d: and then nobody fidgets" % count)
		_end(w)


## Who walks by goes round; who stands is not moved, and one who comes and stays is the one to shuffle, with his legs moving.
static func _walker_goes_round(t) -> void:
	var w := _town(2)
	var room: ElbowRoom = w[2]
	var stands: Person = w[3][0]
	var walks: Person = w[3][1]
	_stand(walks, w[4] + Vector2(1.5, 0.0), 0.0)
	walks._goal = w[4] - Vector2(9.0, 0.0)
	walks._target = walks._goal
	room.lanes = false
	_run(room, 0.2)
	var closest := INF
	var moved := 0.0
	var hop := 0.0
	var was := walks.elbow
	for i in 280:  # frame by frame, as it is played
		walks.ground_pos -= Vector2(DummyEnemy.WALK_SPEED * Person.PACE_RANGE.y / 60.0, 0.0)
		walks._sync_position()
		room._process(1.0 / 60.0)
		closest = minf(closest, ((walks.foot_px() - stands.foot_px()) / ElbowRoom.BODY).length())
		moved = maxf(moved, stands.elbow.length())
		hop = maxf(hop, walks.elbow.distance_to(was))
		was = walks.elbow
	t.check(moved == 0.0, "who stands is not moved by one who walks by")
	t.check(closest > 0.6, "who walks through his spot goes round him (%.2f)" % closest)
	t.check(hop < 2.0, "and never hops (%.1f px in a frame)" % hop)
	_run(room, 3.0)
	t.check(walks.elbow.length() < 0.5, "then he is back on his way (%s)" % walks.elbow)
	_stand(walks, w[4], 0.2)
	walks.walk_anim_until = 0.0
	room.step(1.0 / ElbowRoom.HZ)
	t.check(stands.elbow == Vector2.ZERO and walks.elbow != Vector2.ZERO and walks.walk_anim_until > walks._life_t, "the later comer steps over, on his feet")
	_end(w)


## Talkers, sleepers and those with a place of their own stay on it; the others make room.
static func _own_places(t) -> void:
	var holds := {
		"in a conversation": func(p: Person) -> void: p.talking = true,
		"asleep": func(p: Person) -> void: p.mind = Person.Mind.ASLEEP,
		"in his rank": func(p: Person) -> void: p.stand_face = Vector2(1.0, 0.0),
		"under a load": func(p: Person) -> void: p.carry_left = 9.0,
		"on the ground": func(p: Person) -> void: p._down_left = 9.0,
	}
	for how: String in holds:
		var w := _town(2)
		var a: Person = w[3][0]
		a._still_t = 0.2  # else the later comer, who would move over
		holds[how].call(a)
		_run(w[2], 2.0)
		t.check(a.elbow == Vector2.ZERO and _nearest(w[3]) > 0.85, "one %s is not moved, the other makes room" % how)
		_end(w)
	var v := _town(2)
	_run(v[2], 2.0)
	var moved: Person = v[3][0] if v[3][0].elbow != Vector2.ZERO else v[3][1]
	moved.stand_face = Vector2(1.0, 0.0)
	_run(v[2], 2.0)
	t.check(moved.elbow == Vector2.ZERO, "one given a place in a rank steps onto it")
	_end(v)


## Nobody is drawn inside a wall: on the last open cell beside a house everyone is moved to open ground.
static func _open_ground(t) -> void:
	var w := _town(4)
	var grid: WalkGrid = w[0][2]
	var edge := Vector2.INF
	for x in 60:
		var g: Vector2 = w[4] + Vector2(x * 0.1, 0.0)
		if not grid.walkable(g + Vector2(0.1, 0.0)):
			edge = g
			break
	t.check(edge != Vector2.INF, "there is a wall by the market")
	for p: Person in w[3]:
		_stand(p, edge)
	_run(w[2], 3.0)
	var open := true
	for p: Person in w[3]:
		open = open and grid.walkable(p.seen_ground())
	t.check(open and _nearest(w[3]) > 0.0, "beside a wall they part along it (%.2f)" % _nearest(w[3]))
	_end(w)


static func _alone(t) -> void:
	var w := _town(1)
	var p: Person = w[3][0]
	_run(w[2], 1.0)
	t.check(p.elbow == Vector2.ZERO and p.seen_ground() == p.ground_pos, "one alone stands where he stands")
	p.elbow = Vector2(8.0, 4.0)
	t.check(p.seen_ground().is_equal_approx(p.ground_pos + Vector2(0.25, 0.0)), "the player points at him where he is drawn")
	_end(w)


## A frightened town with and without elbow room: the same people in the same places, minds and random numbers.
## The camera sees the middle of the market only, so that people come into view and leave it: how often a person thinks hangs on whether he
## is in view, and that must not hang on where he is drawn.
static func _nothing_changes(t) -> void:
	var ends: Array = []
	var drawn := 0
	var edge := 0
	var view := Person.view
	var centre := Iso.ground_to_screen(TownLayout.MARKET_SQUARE.get_center())
	for on in [false, true]:
		var made := CM._setup()
		var crowd: Crowd = made[0]
		var room := ElbowRoom.new().setup(crowd)
		for i in 240:
			Person.frame_no = i
			Person.view = Rect2(centre - Vector2(320.0, 170.0), Vector2(640.0, 340.0))
			if i == 60:
				crowd.on_cast(TownLayout.MARKET_SQUARE.get_center())
			crowd.step_people(1.0 / 30.0)
			crowd.advance(1.0 / 30.0)
			if on and i % 2 == 0:
				room.step(1.0 / 15.0)
		var now: Array = [crowd._rng.state]
		for p in crowd.citizens + crowd.soldiers:
			if is_instance_valid(p):
				now.append([p.ground_pos, p.mind, p.stay_left, p.rng.state])
				drawn += int(on and p.elbow != Vector2.ZERO)
				edge += int(on and not p._seen)
		ends.append(now)
		room.free()
		CM._done(made)
	Person.frame_no = -1
	Person.view = view
	t.check(drawn > 10 and edge > 10, "%d people were drawn aside, %d were out of view" % [drawn, edge])
	t.check(ends[0] == ends[1], "and the town did exactly what it does without")
