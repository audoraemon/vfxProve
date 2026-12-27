extends RefCounted
## ElbowRoom: nobody is drawn on top of another, and nothing but the drawing knows.

const CM := preload("res://tests/test_clear_mind.gd")
## Ground with no wall for five cells round, for those who walk.
const GREEN := Vector2(20.75, 3.75)


static func run(t) -> void:
	_allowed(t)
	_one_spot(t)
	_walker_goes_round(t)
	_meet(t)
	_side_by_side(t)
	_arrives(t)
	_in_the_press(t)
	_no_shaking(t)
	_walks_evenly(t)
	_legs_keep_up(t)
	_straight_off(t)
	_own_places(t)
	_open_ground(t)
	_alone(t)
	_nothing_changes(t)
	_pets_make_way(t)
	_pet_at_heel(t)
	_company(t)
	_shoppers(t)


static func _allowed(t) -> void:
	t.check(ElbowRoom.enabled, "elbow room is on")
	t.check(not ElbowRoom.allowed(PackedStringArray()), "none headless, so the references are as they were")
	t.check(ElbowRoom.allowed(PackedStringArray(["--elbow-room"])), "--elbow-room asks for it")
	t.check(not ElbowRoom.allowed(PackedStringArray(["--elbow-room", "--no-elbow-room"])), "--no-elbow-room refuses it")
	ElbowRoom.forced = true
	t.check(ElbowRoom.allowed(PackedStringArray()), "a test can force it")
	ElbowRoom.forced = false


## [made, crowd, room, people, at]: `count` citizens standing on one spot of the market (or `on` one of their own), everybody else away.
static func _town(count: int, on := TownLayout.MARKET_SQUARE.get_center()) -> Array:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var at: Vector2 = (made[2] as WalkGrid).nearest_walkable(on)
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


## Walks `p` on by a sixtieth of a second along `way` (a ground direction), as the crowd would.
static func _tread(p: Person, way: Vector2) -> void:
	p.ground_pos += way * p.walk_speed / 60.0
	p._still_t = 0.0
	p._sync_position()
	if p.elbow_moving:
		ElbowRoom.glide(p, 1.0 / 60.0)


## How `people`, going the `ways` they go, are drawn for `seconds`, frame by frame as it is played: [how near they came (bodies), the
## fastest anybody was moved aside (a share of his own speed), how often somebody was moved one way and then the other, the least anybody
## got on along his own way (a share of his speed)].
static func _film(room: ElbowRoom, people: Array, ways: Array, seconds: float) -> Array:
	var near := INF
	var slide := 0.0
	var turns := 0
	var on := INF
	var hand := [0, 0]
	var turned := [people[0].elbow, people[1].elbow]
	for f in int(seconds * 60.0):
		var feet := [people[0].foot_px(), people[1].foot_px()]
		var asides := [people[0].elbow, people[1].elbow]
		for k in 2:
			if ways[k] != Vector2.ZERO:
				_tread(people[k], ways[k])
		room._process(1.0 / 60.0)
		for k in 2:
			var p: Person = people[k]
			var speed: float = Iso.ground_to_screen(ways[k] * p.walk_speed).length()
			if speed == 0.0:
				continue
			slide = maxf(slide, Iso.screen_to_ground(p.elbow - asides[k]).length() * 60.0 / p.walk_speed)
			var dir: Vector2 = Iso.ground_to_screen(ways[k]).normalized()
			on = minf(on, (p.foot_px() - feet[k]).dot(dir) * 60.0 / speed)
			var side: float = (p.elbow - turned[k]).dot(dir.orthogonal())
			if absf(side) > 1.0:
				turns += int(hand[k] == -int(signf(side)))
				hand[k] = int(signf(side))
				turned[k] = p.elbow
		near = minf(near, _nearest(people))
	return [near, slide, turns, on]


static func _walk(p: Person, from: Vector2, goal: Vector2) -> void:
	_stand(p, from, 0.0)
	p.elbow_left = ElbowRoom.SETTLE  # he was on the screen before
	p._goal = goal
	p._target = goal


## Who walks by goes round in good time, at a slant; who stands is not moved, and one who comes and stays takes the steps.
static func _walker_goes_round(t) -> void:
	var w := _town(2, GREEN)
	var room: ElbowRoom = w[2]
	var stands: Person = w[3][0]
	var walks: Person = w[3][1]
	var way := Vector2(-1.0, 0.0)
	_walk(walks, w[4] - way * 2.5, w[4] + way * 9.0)
	room.lanes = false
	var film := _film(room, [stands, walks], [Vector2.ZERO, way], 8.0)
	t.check(stands.elbow == Vector2.ZERO, "who stands is not moved by one who walks by")
	t.check(film[0] > 0.85, "who walks through his spot goes round him (%.2f)" % film[0])
	t.check(film[1] <= ElbowRoom.SLIP + 0.01, "at a slant, never thrown aside (%.2f of his own speed)" % film[1])
	t.check(film[2] <= 1, "out to one side and back, once (%d turns)" % film[2])
	t.check(walks.elbow.length() < 0.5, "then he is back on his way (%s)" % walks.elbow)
	_stand(walks, w[4], 0.2)
	walks.walk_anim_until = 0.0
	room.step(1.0 / ElbowRoom.HZ)
	t.check(stands.elbow == Vector2.ZERO and walks.elbow != Vector2.ZERO and walks.walk_anim_until > walks._life_t and walks.elbow_face >= 0,
		"the later comer steps over, on his feet")
	_run(room, 2.0)
	t.check(_nearest(w[3]) > 0.85 and walks.elbow_face == -1, "to a free place, and looks again where he looked (%.2f)" % _nearest(w[3]))
	_end(w)


## Two who come at each other on one line pass before they touch.
static func _meet(t) -> void:
	for way: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7071, -0.7071), Vector2(0.7071, 0.7071)]:
		var w := _town(2, GREEN)
		var room: ElbowRoom = w[2]
		room.lanes = false
		var a: Person = w[3][0]
		var b: Person = w[3][1]
		_walk(a, w[4] - way * 1.5, w[4] + way * 9.0)
		_walk(b, w[4] + way * 1.5, w[4] - way * 9.0)
		var film := _film(room, w[3], [way, -way], 5.0)
		t.check(film[0] > 0.8, "two who meet pass clear of each other (%.2f)" % film[0])
		t.check(film[1] <= ElbowRoom.SLIP + 0.01 and film[3] > 0.55, "at a slant, neither thrown aside nor held back (%.2f, %.2f)" % [film[1], film[3]])
		t.check(film[2] <= 2, "each out and back once at most (%d turns)" % film[2])
		_end(w)


## Two who go the same way at the same pace on one spot draw apart and stay so: they do not bounce off each other all along the street.
static func _side_by_side(t) -> void:
	var w := _town(2, GREEN)
	var room: ElbowRoom = w[2]
	var way := Vector2(-1.0, 0.0)
	for p: Person in w[3]:
		_walk(p, w[4], w[4] + way * 20.0)
	var first := _film(room, w[3], [way, way], 3.0)
	var later := _film(room, w[3], [way, way], 5.0)
	t.check(first[1] <= ElbowRoom.SLIP + 0.01, "two on one line draw apart at a slant (%.2f)" % first[1])
	t.check(later[0] > 0.8 and later[2] == 0, "and go on side by side (%.2f, %d turns)" % [later[0], later[2]])
	_end(w)


## Who comes to a place somebody has walks straight to a free one beside it: he is not pushed back from it, and has no steps to take after.
static func _arrives(t) -> void:
	var w := _town(2, GREEN)
	var room: ElbowRoom = w[2]
	var way := Vector2(-1.0, 0.0)
	var stands: Person = w[3][0]
	var comes: Person = w[3][1]
	_walk(comes, w[4] - way * 3.0, w[4])
	var seconds := 3.0 / comes.walk_speed
	var film := _film(room, [stands, comes], [Vector2.ZERO, way], seconds)
	t.check(film[3] > 0.45, "who arrives never walks on the spot (%.2f of his speed)" % film[3])
	t.check(_nearest(w[3]) > 0.8 and stands.elbow == Vector2.ZERO, "and is beside the other when he is there (%.2f)" % _nearest(w[3]))
	var there := comes.elbow
	comes._still_t = 0.2
	comes._goal = Vector2.INF
	_run(room, 3.0)
	t.check(comes.elbow.distance_to(there) < 3.0, "where he stays (%.1f px)" % comes.elbow.distance_to(there))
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
	v = _town(2)
	_run(v[2], 2.0)
	moved = v[3][0] if v[3][0].elbow != Vector2.ZERO else v[3][1]
	moved.stand_face = Vector2(1.0, 0.0)
	moved._still_t = 0.3
	v[2].step(0.2)
	t.check(moved.elbow_to != Vector2.ZERO, "but not at a halt of a moment on the march")
	moved.stand_face = Vector2.INF
	moved.carry_left = 9.0
	_run(v[2], 2.0)
	t.check(moved.elbow == Vector2.ZERO, "one who takes up a load is under it at once")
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


## On a battlefield men in the press step to and fro about one spot: two of them take a place each and keep it, they do not dance.
static func _in_the_press(t) -> void:
	var w := _town(2, GREEN)
	var room: ElbowRoom = w[2]
	room.setup(w[1], false)
	var people: Array = w[3]
	for p: Person in people:
		_walk(p, w[4], w[4] + Vector2(1.0, 0.0))
	var asides := {}
	for f in 360:
		var way := Vector2(1.0 if (f / 15) % 2 == 0 else -1.0, 0.0)
		for p: Person in people:
			p._target = p.ground_pos + way
			p._goal = p._target
			_tread(p, way)
		room._process(1.0 / 60.0)
		if f > 180:
			asides[[people[0].elbow_to, people[1].elbow_to]] = true
	t.check(_nearest(people) > 0.65 and asides.size() == 1, "two in the press take a place each and keep it (%.2f, %d places)" % [_nearest(people), asides.size()])
	_end(w)


## A calm walker steps every second frame (Person.CALM_EVERY). His step aside must move with that step, never between: else the picture, which
## goes by whole pixels, goes a pixel on and a pixel back, and he shakes as he walks (the user saw it, 2026-12-26).
static func _no_shaking(t) -> void:
	for way: Vector2 in [Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0).normalized(), Vector2(1.0, -1.0).normalized()]:
		var w := _town(2, GREEN)
		var room: ElbowRoom = w[2]
		var p: Person = w[3][0]
		var stands: Person = w[3][1]
		stands.ground_pos = w[4]
		stands._still_t = 9.0
		_walk(p, w[4] - way * 2.0, w[4] + way * 2.0)
		p._sync_position()
		var saw := p.foot_px().round()
		var last := [0, 0]
		var when := [-99, -99]
		var shakes := 0
		var aside := 0.0
		for f in 180:
			Person.frame_no = f
			if p._idle > 0.0:
				break
			p.frame(1.0 / 60.0)
			room._process(1.0 / 60.0)
			var now := p.foot_px().round()
			for a in 2:
				var went := int(signf(now[a] - saw[a]))
				if went != 0:
					shakes += int(last[a] == -went and f - when[a] <= 20)
					last[a] = went
					when[a] = f
			saw = now
			aside = maxf(aside, p.elbow.length())
		Person.frame_no = -1
		t.check(aside > 3.0 and shakes <= 1, "going %s round somebody he does not shake (%d times; %.1f px aside)" % [way, shakes, aside])
		_end(w)


## A calm walker in the picture (Person.smooth): he moves in every frame, never back, also over the bends where he misses a step; and the rules
## step him exactly as they do without it.
static func _walks_evenly(t) -> void:
	var routes := []
	for smooth in [false, true]:
		var w := _town(1, GREEN)
		var p: Person = w[3][0]
		var way := Vector2(1.0, 0.0)
		Person.smooth = smooth
		DummyEnemy.screen_px = 6.0 if smooth else 1.0
		_stand(p, w[4] - way * 1.5, 0.0)
		p._goal = w[4] + way * 1.5
		p._path = PackedVector2Array([w[4] - way, w[4] - way * 0.5, w[4], w[4] + way * 0.5, w[4] + way, w[4] + way * 1.5])
		p._leg = 0
		p._idle = 0.0
		p._pick_target()
		var route := []
		var stops := 0
		var least := INF
		var most := 0.0
		var beside := 0.0
		var x := p.position.x
		for f in 150:
			Person.frame_no = f
			p.frame(1.0 / 60.0)
			route.append(p.ground_pos)
			if f > 5 and f < 120:
				var went := p.position.x - x
				stops += int(went <= 0.0)
				least = minf(least, went)
				most = maxf(most, went)
				beside = maxf(beside, p.position.distance_to(Vector2(p.stand_px.x, p.position.y)))
			x = p.position.x
		Person.frame_no = -1
		Person.smooth = false
		DummyEnemy.screen_px = 1.0
		routes.append(route)
		if smooth:
			t.check(stops == 0 and least > 0.0, "he moves on in every frame, over the bends too (%d stops)" % stops)
			t.check(most - least < 0.4, "in even steps (%.2f to %.2f px)" % [least, most])
			t.check(beside <= Person.MOST_LEAD + 1.0, "and is drawn where he is (%.1f px beside)" % beside)
		else:
			t.check(stops > 40, "without it he moves by whole pixels, with stops (%d)" % stops)
		_end(w)
	t.check(routes[0] == routes[1], "the rules step him the same, drawn smoothly or not")


## His legs go as fast as the ground passes under him, or he seems to float: a townsman's faster than his clip was drawn, a child's faster still, whose
## steps are small. A soldier's go with his rank's, which a rank layer draws by the bare clock.
static func _legs_keep_up(t) -> void:
	var grown := Person.new()
	var child := Person.new()
	var soldier := Person.new()
	for p: Person in [grown, child, soldier]:
		p.pace = 1.0
		p.profile = CitizenProfile.new()
	child.profile.role = CitizenProfile.Role.CHILD
	soldier.soldier = true
	t.check(child.is_child() and not grown.is_child(), "a child and a grown man")
	t.check(grown._legs(8) > 1.0 and child._legs(8) > grown._legs(8) and soldier._legs(8) == 1.0,
		"a child's legs go faster than a man's (%.2f, %.2f), a soldier's as drawn (%.2f)" % [child._legs(8), grown._legs(8), soldier._legs(8)])
	t.check(is_equal_approx(grown._legs(6) / 6.0, grown._legs(8) / 8.0), "a step takes as long in a clip of six pictures as in one of eight")
	for p: Person in [grown, child, soldier]:
		p.free()


## A new route begins in the middle of the cell one stands in, here behind him. In the picture nobody turns back to it, and the rules go there as they always did.
static func _straight_off(t) -> void:
	var routes := []
	for smooth in [false, true]:
		var w := _town(1, GREEN)
		var p: Person = w[3][0]
		var cell: Vector2 = w[1]._grid.id_to_world(w[1]._grid.world_to_id(GREEN))
		Person.smooth = smooth
		DummyEnemy.screen_px = 6.0 if smooth else 1.0
		_stand(p, cell + Vector2(0.2, 0.0), 0.0)
		p.set_goal(cell + Vector2(3.0, 0.0))
		t.check(p._target.x < p.ground_pos.x, "the rules begin a route in the middle of the cell (%s from %s)" % [p._target, p.ground_pos])
		var route := []
		var back := 0.0
		var beside := 0.0
		var x := p.position.x
		var faces := {}
		for f in 90:
			Person.frame_no = f
			p.frame(1.0 / 60.0)
			route.append(p.ground_pos)
			back += maxf(x - p.position.x, 0.0)
			x = p.position.x
			beside = maxf(beside, p.lag.length())
			if f > 4:
				faces[p._sprite_pose_code() & 3] = true
		t.check((p._short == Vector2.ZERO) and p.foot_px().distance_to(Iso.ground_to_screen(p.ground_pos)) <= Person.MOST_LEAD, "and is drawn where he is again")
		Person.frame_no = -1
		Person.smooth = false
		DummyEnemy.screen_px = 1.0
		routes.append(route)
		if smooth:
			t.check(back < 0.5, "he is not drawn going back (%.1f px)" % back)
			t.check(faces.size() == 1, "nor turning (%s)" % [faces.keys()])
			t.check(beside < 18.0, "for that he is drawn at most %.1f px beside himself" % beside)
		else:
			t.check(back > 3.0, "without it he goes back first (%.1f px)" % back)
		_end(w)
	t.check(routes[0] == routes[1], "the rules know nothing of it")


## A town with `count` people on one spot and one dog of its own, `off` cells from them; the rest of its dogs and cats are gone.
static func _with_dog(count: int, on: Vector2, off: Vector2) -> Array:
	AnimalPack.enabled = true
	var w := _town(count, on)
	AnimalPack.enabled = false
	var pack: AnimalPack = w[1].animals
	while pack.animals.size() > 1:
		pack.take(pack.animals[-1])
	var dog: Animal = pack.animals[0]
	dog.breed = Animal.Breed.HOUND
	dog.state = Animal.State.WANDER
	dog.wait = 99.0
	dog.ground_pos = w[4] + off
	dog.sync_position()
	w.append(dog)
	return w


## How much of the dog the people hide as they are drawn.
static func _hidden(dog: Animal, people: Array) -> float:
	var sum := 0.0
	for p: Person in people:
		sum += ElbowRoom._hides(dog.foot_px() - p.foot_px())
	return sum


## Right behind somebody a dog's ears would look like his. It gets up and takes a few steps; he does not mind it.
static func _pets_make_way(t) -> void:
	for off: Vector2 in [Vector2.ZERO, Vector2(-0.3, -0.3), Vector2(-0.35, -0.1)]:
		var w := _with_dog(1, GREEN, off)
		var room: ElbowRoom = w[2]
		var p: Person = w[3][0]
		var dog: Animal = w[5]
		room.step(1.0 / ElbowRoom.HZ)
		p._still_t = 5.0
		dog.elbow = Vector2.ZERO  # it sat there before he came
		dog.elbow_to = Vector2.ZERO
		dog._since_move = 9.0
		dog.sync_position()
		var hid := _hidden(dog, w[3])
		var walked := false
		var fast := 0.0
		for f in 180:
			var at := dog.position
			dog.tick_visual(1.0 / 60.0)
			room._process(1.0 / 60.0)
			walked = walked or dog._pose_now() == &"walk"
			fast = maxf(fast, Iso.screen_to_ground(dog.position - at).length() * 60.0)
		t.check(hid > 0.2 and _hidden(dog, w[3]) < 0.1, "a dog behind somebody (%s) comes out (%.2f hidden, then %.2f)" % [off, hid, _hidden(dog, w[3])])
		t.check(walked and fast <= dog.speed() * 1.05 and dog._pose_now() != &"walk", "on its feet (%.2f cells a second), and sits again" % fast)
		t.check(dog.ground_pos == w[4] + off and p.elbow == Vector2.ZERO, "only its picture moved, and nobody made way for it")
		t.check(dog.seen_ground().distance_to(dog.ground_pos) < 1.0 and dog.position == dog.foot_px(), "it is picked where it is seen")
		var there := dog.elbow
		_run(room, 3.0)
		t.check(dog.elbow == there, "and then it does not fidget")
		_end(w)


## A dog that tags along goes beside its man, not in his back.
static func _pet_at_heel(t) -> void:
	var w := _with_dog(1, GREEN, Vector2(-0.25, -0.25))
	var room: ElbowRoom = w[2]
	var p: Person = w[3][0]
	var dog: Animal = w[5]
	var way := Vector2(0.7071, 0.7071)
	_walk(p, w[4], w[4] + way * 9.0)
	dog.state = Animal.State.FOLLOW
	dog.target = p
	dog.wait = -20.0
	dog.elbow_at = Iso.ground_to_screen(dog.ground_pos)
	var last := 0.0
	var turns := 0
	var side := 0.0
	for f in 240:
		_tread(p, way)
		dog.ground_pos += way * p.walk_speed / 60.0
		dog._since_move = 0.0
		dog.sync_position()
		var x := dog.elbow.x
		room._process(1.0 / 60.0)
		var step := dog.elbow.x - x
		if step != 0.0:
			turns += int(side * step < 0.0)
			side = step
		if f >= 120:
			last = maxf(last, _hidden(dog, w[3]))
	t.check(last < 0.35, "a dog that follows somebody down the screen goes beside him (at most %.2f hidden)" % last)
	t.check(turns <= 1, "and does not weave (%d turns)" % turns)
	_end(w)


## Those who stand about together look at each other; a shopper looks at the stall; and the rules turn nobody.
static func _company(t) -> void:
	var w := _town(4, GREEN)
	var people: Array = w[3]
	var own := []
	for p: Person in people:
		p.last_place = RoutineManager.Place.LEISURE
		own.append([p._facing, p._back])
	_run(w[2], 4.0)
	var mid := Vector2.ZERO
	for p: Person in people:
		mid += p.foot_px() / people.size()
	var away := 0
	for p: Person in people:
		var to := mid - p.foot_px()
		var face: int = p.drawn_facing()
		var looks := Vector2(1.0 if face % 2 == 0 else -1.0, -0.5 if face >= PeopleArt.Facing.NE else 0.5)
		away += int(looks.dot(Vector2(to.x, to.y * 2.0)) < 0.0)
	t.check(away == 0, "nobody of four turns his back to the others (%d)" % away)
	t.check(own == people.map(func(p: Person) -> Array: return [p._facing, p._back]), "in the picture alone")
	var p: Person = people[0]
	p.last_place = RoutineManager.Place.ERRAND
	_run(w[2], 2.0)
	t.check(p.drawn_facing() == PeopleArt.Facing.NE, "a shopper looks at the stall")
	p.mind = Person.Mind.POST
	_run(w[2], 1.0)
	t.check(p.elbow_gaze == -1, "one with a duty looks where he is told to")
	_end(w)
	w = _town(1, GREEN)
	_run(w[2], 2.0)
	t.check(w[3][0].elbow_gaze == -1, "who stands alone looks where he looked")
	_end(w)


## A shopper is drawn the step beside his place before the stall at which the next awning does not hide him, and the rules know nothing of it.
static func _shoppers(t) -> void:
	for id: StringName in [&"capital", &"aldermere"]:
		City.use(id)
		var env := EnvironmentField.new()
		var town := Town.new()
		town.build(env)
		var ground := WalkGrid.new().setup(env, town)
		var places: Array = City.current().anchors().stall
		var steps := City.current().stall_steps()
		t.check(steps.size() == places.size() and steps.size() == City.current().stalls().size(), "%s: a step for each stall (%d)" % [id, steps.size()])
		var bad: Array = []
		for i in steps.size():
			if steps[i] != Vector2.ZERO and (not ground.walkable(places[i] + Iso.screen_to_ground(steps[i]))
					or (steps[i] / (ElbowRoom.BODY * ElbowRoom.REACH)).length() > 1.0):
				bad.append(i)
		t.check(bad.is_empty(), "%s: each onto open ground and no farther than anybody steps aside (%s)" % [id, bad])
		town.free()
	var at: Vector2 = City.current().anchors().stall[0]
	var step: Vector2 = City.current().stall_steps()[0]
	t.check(step != Vector2.ZERO, "Aldermere's first stall has one")
	var w := _town(2, at)
	var room: ElbowRoom = w[2]
	var p: Person = w[3][0]
	var other: Person = w[3][1]
	other.inside = true
	p.anchor = at
	_stand(p, at)
	p.last_place = RoutineManager.Place.LEISURE
	_run(room, 2.0)
	t.check(p.elbow == Vector2.ZERO, "who is there for something else stands where he is")
	p.last_place = RoutineManager.Place.ERRAND
	p.elbow_left = -1.0
	_run(room, 0.2)
	t.check(p.elbow == step and p.ground_pos == at, "a shopper who comes into view stands where he is seen, in the picture alone (%s)" % p.elbow)
	_run(room, 3.0)
	t.check(p.elbow == step, "and stays there")
	other.inside = false
	other.anchor = at
	other.last_place = RoutineManager.Place.ERRAND
	_stand(other, at, 0.5)
	other.elbow_left = -1.0
	_run(room, 3.0)
	t.check(p.elbow == step and _nearest(w[3]) > 0.8, "a second finds a place beside him (%.2f)" % _nearest(w[3]))
	_end(w)
	w = _town(2, at)
	room = w[2]
	p = w[3][0]
	_stand(w[3][1], GREEN)  # (_film() wants two)
	p.anchor = at
	p.last_place = RoutineManager.Place.ERRAND
	var way := Vector2.ZERO
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		if way == Vector2.ZERO and room._crowd._grid.clear_line(at - d * 2.0, at):
			way = d
	_walk(p, at - way * 2.0, at)
	var film := _film(room, [p, w[3][1]], [way, Vector2.ZERO], 2.0 / p.walk_speed)
	t.check(way != Vector2.ZERO and film[2] <= 1, "he walks up to it without turning about (%d turns)" % film[2])
	t.check(p.elbow.distance_to(step) < 6.0, "and is all but there when he arrives (%s of %s)" % [p.elbow, step])
	p._still_t = 0.2
	p._goal = Vector2.INF
	_run(room, 2.0)
	t.check(p.elbow == step, "where he stays")
	_end(w)
