class_name ElbowRoom
extends Node
## Keeps people from being drawn on top of each other. The town sends everybody who visits one stall, well or guard post to one and the
## same point, and all who walk one street along one line, so at any moment more than a quarter of them stood too close to tell apart, up to
## four on one spot. A few times a second everyone on the screen looks about him, and is drawn a little aside of where he is
## (DummyEnemy.elbow), as people do it: long before they would touch.
##  - Who walks sees who is in his way a second or two ahead, drifts to one side of his path at a slant, and is past before they touch.
##  - Who is about to arrive walks straight to a free place beside those who stand there.
##  - Who stands is never moved by one who walks. Of two who stand on one spot the later comer takes a few steps to a free place, once.
## Nobody is moved because he was touched: the first version did that, and people looked as if they shoved each other out of the way.
##  - A dog or a cat makes way for people, never they for it. Right behind somebody its ears and tail would look like his.
##  - People who stand about together look at each other, and a shopper at the stall. He stands where the next stall's awning does not hide him.
## Drawing only: where a person stands (ground_pos), what he thinks and what a power reaches are as they were. Whatever is drawn at a
## person's feet asks DummyEnemy.foot_px(), and what the player points at asks seen_ground().

## How near two people's feet may be drawn, sideways and in depth, in world pixels; the mounted and the great are larger.
const BODY := Vector2(14.0, 9.0)
const UNIT := Vector2(1.0 / 14.0, 1.0 / 9.0)  # one pixel, in bodies
const BODY_OF := {"halcyon_rider": Vector2(26.0, 13.0), "halcyon_rider_captain": Vector2(26.0, 13.0), "holy_knight": Vector2(26.0, 13.0),
	"champion": Vector2(18.0, 11.0)}
## How often a second each of them looks about him.
const HZ := 5.0
## How far ahead a walker looks, in seconds and in pixels of his own way (who runs covers more ground in a second).
const AHEAD := 2.0
const AHEAD_PX := 64.0
## How fast a walker drifts aside, and closes in on his place when he arrives, as a share of his own speed over the ground: he walks at a
## slant, no more.
const SLIP := 0.42
const CLOSE_IN := 0.45
## When two pass each other a walker counts on the other where he will be drawn in this many seconds, not where he means to get to.
const SOON := 0.5
## The least of either, in pixels a second, and the pace of the steps one takes who already stands, in cells a second.
const CREEP := 4.0
const STEP := 0.55
## The farthest anybody is drawn from where he stands, in his own bodies.
const REACH := 1.5
## Everybody who walks a street keeps a line of his own, up to this far beside the route.
const LANE := Vector2(7.0, 3.5)
## Seconds after he came to a stand in which one may still take steps to a free place; then he stays, even if it is tight.
const SETTLE := 2.5
## Standing for longer than this is standing.
const STILL := 0.15
## Who gets on at less than this share of his pace gets nowhere: in the press of a battle men step to and fro about one spot.
const HOVER := 0.35
## A rank on the march halts for less than this between two steps; a man who has stood so long steps onto his very place.
const DRESS := 1.5
## Two who stand may be this much into each other (a share of a body) before one of them bothers.
const TIGHT := 0.3
## For the moment in which two pass each other they need no more room than this (a share of a body).
const PASSING := 0.9
## To stand on somebody is so much worse than to brush past him.
const STAYING := 2.0
## A step aside of less than this many pixels needs no legs.
const LEGS := 1.5
## A longer step than this (pixels) he turns to; a shorter one he takes as he stands.
const TURNS := 7.0
## Where a free place is looked for, in bodies: this many ways round, at these distances.
const WAYS := 12
const RINGS: Array[float] = [1.02, 1.3, 1.5, 0.7]
## What a walker thinks of doing about those in his way, in bodies: to pass on either side of them (x), to hang back or hurry a little (y).
const SIDES: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(-0.5, 0.0), Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(1.4, 0.0),
	Vector2(-1.4, 0.0), Vector2(0.0, -0.7), Vector2(0.0, 0.7), Vector2(0.6, -0.6), Vector2(-0.6, -0.6), Vector2(0.6, 0.6), Vector2(-0.6, 0.6)]

## How near a pet may be drawn to a person's feet, in pixels: sideways, behind him (it shows over his shoulder until it is that far up the
## screen) and before him; and to another pet.
const PET := Vector2(13.0, 30.0)
const PET_BEFORE := 6.0
const PET_PET := Vector2(13.0, 7.0)
## A pet that walks minds only who will be in its way both so soon and so late, in seconds: whom it merely passes it passes.
const PET_SOON := 0.4
const PET_LATE := 1.2
## Where a pet looks for a free place, in pixels, and what each pixel is worth against being half behind somebody.
const PET_RINGS: Array[float] = [8.0, 14.0, 20.0, 27.0]
const PET_FAR := 0.012
## Who stands looks at those within this many pixels who stand too (depth counts double), after this many seconds, and thinks about it again
## every so many looks.
const COMPANY := 46.0
const GAZE_AFTER := 0.5
const GAZE_EVERY := 5
## One is well to one side, or well up or down the screen, from this share on; else he keeps the side he shows.
const GAZE_EDGE := 0.25

## People are found by the square of the screen they are in: CELL pixels, in a table of (MASK + 1) by (MASK + 1).
const CELL := 64.0
const MASK := 31

## KEPT: drawn where keep_at() has him. To the others he is as one FIXED; he does not look about him, not even when he has
## been let go since this look gathered him.
enum Way { FIXED, STANDS, HOVERS, WALKS, KEPT }

## Whether there is elbow room at all, and whether even headless or in a scripted run (only tests and dev tools set that).
static var enabled := true
static var forced := false

## Walkers keep lines of their own (LANE): in a town, not on a battlefield, where a rank is a rank.
var lanes := true

var _crowd: Crowd
var _owed := 0.0
## Seconds between this look and the last.
var _span := 1.0 / HZ
## Everyone on the screen at this look: who, where he truly is, how fast he goes (pixels, pixels a second), the step aside he means to
## have and how far he will have got with it in a moment (SOON), his body, how he moves, the seconds until he arrives (INF: he only
## passes), where that is (else where he is), and how long he has stood.
var _who: Array = []
var _at := PackedVector2Array()
var _go := PackedVector2Array()
var _aside := PackedVector2Array()
var _soon := PackedVector2Array()
var _body := PackedVector2Array()
var _way := PackedByteArray()
var _left := PackedFloat32Array()
var _end := PackedVector2Array()
var _stood := PackedFloat32Array()
## The table of squares: the first of each, and after everyone the next in his square; -1 ends it.
var _first := PackedInt32Array()
var _after := PackedInt32Array()
## The next to look about him (_process() has everyone look once, a few a frame).
var _next := 0
## The town's dogs and cats, looked at after the people; and how many times everyone has looked.
var _pets: Array = []
## The carts in the streets stand after the people in the lists: from which place on, and whose each is.
var _carts_from := 0
var _whose: Array = []
var _looks := 0
## The place before a stall -> the step aside at which a shopper there is seen (CityDef.stall_steps()).
var _stalls := {}
## Who may come near the one who looks: how far off they are and how fast they close (in bodies), from when until when, and what a pixel is
## in bodies of theirs and his.
var _n := 0
var _n_off := PackedVector2Array()
var _n_go := PackedVector2Array()
var _n_from := PackedFloat32Array()
var _n_for := PackedFloat32Array()
var _n_unit := PackedVector2Array()
## Where the one who looks is drawn now, and how fast he can drift aside from there, in pixels a second.
var _from := Vector2.ZERO
var _drift := 0.0


## Whether this run has elbow room: a person plays it, or --elbow-room asks for it; never with --no-elbow-room.
static func allowed(args: PackedStringArray) -> bool:
	return enabled and not "--no-elbow-room" in args and (forced or "--elbow-room" in args or TownTalk.played(args))


func setup(crowd: Crowd, in_town := true) -> ElbowRoom:
	_crowd = crowd
	crowd.ending_hold = false
	lanes = in_town
	_who.clear()
	_pets.clear()
	_next = 0
	_stalls.clear()
	if in_town:
		var places: Array = City.current().anchors().get("stall", [])
		var steps := City.current().stall_steps()
		for i in mini(places.size(), steps.size()):
			if steps[i] != Vector2.ZERO:
				_stalls[places[i]] = steps[i]
	return self


## Everybody looks once in 1 / HZ seconds, a few of them each frame, so that no frame carries all of it.
func _process(delta: float) -> void:
	if not _live():
		return
	_owed += delta
	_pets_go(delta)
	var all := _who.size() + _pets.size()
	if _next < all:
		var last := mini(_next + maxi(ceili(all * delta * HZ * 1.5), 4), all)
		while _next < last:
			_look(_next)
			_next += 1
	elif _owed >= 1.0 / HZ:
		_span = minf(_owed, 0.5)
		_owed = 0.0
		_gather()


## One look of everyone, `delta` seconds after the last, all at once, and the way they go in that time.
func step(delta: float) -> void:
	if not _live():
		return
	_span = delta
	_gather()
	while _next < _who.size() + _pets.size():
		_look(_next)
		_next += 1
	_pets_go(delta)
	for p: Variant in _who:
		if is_instance_valid(p) and p.elbow_moving:
			glide(p, delta)


func _live() -> bool:
	return is_instance_valid(_crowd) and _crowd._field != null and not _crowd.is_frozen() and not _crowd.ending_hold


## Draws one who is on his way aside (elbow_moving) a little farther along it, at the pace he was given. One who stands takes steps, and looks
## where he goes. Person.frame() calls it right after his own step, for the same span of time: he is drawn at whole pixels, and if his step
## aside moved between his own steps (a calm walker takes one every second frame) he would go a pixel on and a pixel back: he would shake.
static func glide(p: Person, delta: float) -> void:
	if p.state != DummyEnemy.State.WANDER or p._frozen > 0.0 or p._down_left > 0.0:
		p.elbow_to = p.elbow
	if p.elbow == p.elbow_to:
		p.elbow_moving = false
		p.elbow_face = -1
		if p.elbow == Vector2.ZERO:  # home, not stopped on the way
			p.homeward = false
		return
	var pace := p.elbow_speed
	if _on_his_way(p):
		p.elbow_face = -1
		if p._still_t > 0.0:  # he misses a step at a bend of his route: so does this
			return
	else:
		var rest := p.elbow_to - p.elbow
		pace = over(rest, STEP)
		if p.elbow_face >= 0 or p._life_t < p.walk_anim_until or rest.length_squared() > LEGS * LEGS:
			p.show_walk(0.1)
			if p.elbow_face < 0 and rest.length_squared() > TURNS * TURNS:
				var right := rest.x > 0.0 if absf(rest.x) > 1.0 else p._facing > 0
				p.elbow_face = (PeopleArt.Facing.NE if right else PeopleArt.Facing.NW) if rest.y < -1.0 \
					else (PeopleArt.Facing.SE if right else PeopleArt.Facing.SW)
	p.elbow = p.elbow.move_toward(p.elbow_to, pace * delta)
	if not p._placing:
		p._sync_drawn()


## `speed` cells a second over the ground is so many pixels a second on the screen when one goes `way`: the ground is seen at a slant.
static func over(way: Vector2, speed: float) -> float:
	var far := way.length()
	return speed * 45.2548 * far / sqrt(way.x * way.x + 4.0 * way.y * way.y) if far > 0.001 else speed * 22.6


## Sends `p` to be drawn `to` beside where he stands, at `pace` pixels a second, or at once (INF). With a place of this room's own he is
## no longer on the way back from his knees; sent to walk to where he stands, he still is (Person.homeward).
func _send(p: Person, to: Vector2, pace: float) -> void:
	if to != Vector2.ZERO or pace == INF:
		p.homeward = false
	p.elbow_to = to
	p.elbow_speed = pace
	if pace == INF:
		p.elbow = to
		p._sync_drawn()
	elif to != p.elbow:
		p.elbow_moving = true


## Everyone in the open and on the screen, and the square he is in.
func _gather() -> void:
	_next = 0
	_who.clear()
	_at.clear()
	_go.clear()
	_aside.clear()
	_soon.clear()
	_body.clear()
	_way.clear()
	_left.clear()
	_end.clear()
	_stood.clear()
	_after.clear()
	_first.resize((MASK + 1) * (MASK + 1))
	_first.fill(-1)
	for e: Variant in _crowd._field._enemies:
		if not is_instance_valid(e) or not e is Person:
			continue
		var p: Person = e
		if not p._seen:
			p.elbow_left = -1.0
			if p.kept:
				continue
			if p.elbow != Vector2.ZERO or p.elbow_moving:  # nobody sees it: he is where he stands, and is asked anew when he comes into view
				p.sort_bias = p.stand_bias
				_send(p, Vector2.ZERO, INF)
			continue
		if p.state != DummyEnemy.State.WANDER or p.inside or p.parked or not p.visible:
			continue
		var g := p.ground_pos  # Iso.ground_to_screen(), written out: this runs for everyone on the screen
		var at := Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0) + p.draw_shift
		var go := Vector2.ZERO
		var left := INF
		var end := at
		var way := Way.STANDS
		if p.kept:
			way = Way.KEPT
		elif p.talking or p._frozen > 0.0 or p._down_left > 0.0 or p._getup_left > 0.0 or p.mind == Person.Mind.ASLEEP or _in_place(p):
			way = Way.FIXED
		elif _on_his_way(p) and not lanes and _hovers(p, g):
			way = Way.HOVERS
		elif _on_his_way(p):
			way = Way.WALKS
			var to := p._target - g
			if p._leg < p._path.size():  # a route goes by half cells, now this way and now that: he looks where it leads
				to = p._path[mini(p._leg + 1, p._path.size() - 1)] - g
			var far := to.length()
			var speed := maxf(p.walk_speed, 0.05)
			if far > 0.001:
				to *= speed / far
				go = Vector2((to.x - to.y) * 32.0, (to.x + to.y) * 16.0)
			var goal := p._target if p._goal == Vector2.INF else p._goal
			left = g.distance_to(goal) / speed
			if left > AHEAD:
				left = INF
			else:
				end = Iso.ground_to_screen(goal) + p.draw_shift
		var i := _who.size()
		_who.append(p)
		_at.append(at)
		_go.append(go)
		_aside.append(p.elbow_to)
		_soon.append(p.elbow if p.elbow == p.elbow_to else p.elbow.move_toward(p.elbow_to, p.elbow_speed * SOON))
		_body.append(BODY if lanes else BODY_OF.get(p._design_name, BODY))  # the mounted and the great fight on the field alone
		_way.append(way)
		_left.append(left)
		_end.append(end)
		_stood.append(p._still_t)
		var drawn := at + p.elbow
		var cell := (floori(drawn.x / CELL) & MASK) + (floori(drawn.y / CELL) & MASK) * (MASK + 1)
		_after.append(_first[cell])
		_first[cell] = i
	_add_carts()
	_looks += 1
	_pets = _crowd.animals.animals.duplicate() if lanes and is_instance_valid(_crowd.animals) else []


## Nobody is drawn in a cart, a donkey or a cart that lies about: they are bodies here, but they do not step aside themselves.
func _add_carts() -> void:
	_carts_from = _who.size()
	_whose.clear()
	if not lanes or not is_instance_valid(_crowd.carts):
		return
	for b: Array in _crowd.carts.bodies():
		var at: Vector2 = b[0]
		var go: Vector2 = b[1]
		var i := _who.size()
		_who.append(null)
		_whose.append(b[2])
		_at.append(at)
		_go.append(go)
		_aside.append(Vector2.ZERO)
		_soon.append(Vector2.ZERO)
		_body.append(BODY)
		_way.append(Way.FIXED if go == Vector2.ZERO else Way.WALKS)
		_left.append(INF)
		_end.append(at)
		_stood.append(INF)
		var cell := (floori(at.x / CELL) & MASK) + (floori(at.y / CELL) & MASK) * (MASK + 1)
		_after.append(_first[cell])
		_first[cell] = i


## Whether body `k` is his own cart.
func _his(k: int, p: Person) -> bool:
	return k >= _carts_from and is_instance_valid(_whose[k - _carts_from]) and _whose[k - _carts_from] == p


## Whether he gets nowhere for all his steps: his way of the last second or so, evened out.
func _hovers(p: Person, g: Vector2) -> bool:
	var got := (g - p.elbow_at) / _span
	p.elbow_at = g
	if got.length_squared() > 16.0:  # he was not looked at a moment ago
		p.elbow_way = Vector2.INF
		return false
	p.elbow_way = got if p.elbow_way == Vector2.INF else p.elbow_way.lerp(got, minf(_span * 2.0, 1.0))
	return p.elbow_way.length() < p.walk_speed * HOVER


## Whether he walks. He misses a tick at a waypoint; where he has arrived he pauses, and already knows where he will go next.
static func _on_his_way(p: Person) -> bool:
	return p._still_t < STILL and p._idle <= 0.0


## On a deck, in a rank, at a drill dummy, at an engine or under a load: his place is part of a picture. One who is still on his way to his
## place in a rank is not in it yet: a body of men comes up in a crowd.
func _in_place(p: Person) -> bool:
	return p.deck_of != null or (p.stand_face != Vector2.INF and p._still_t >= STILL) or (p.drill_face != Vector2.INF and p.anchor == p.post) \
		or p.crew_show_left > 0.0 or p.carry_left > 0.0


## One of them looks about him and makes up his mind where he wants to be drawn.
func _look(i: int) -> void:
	if i >= _who.size():
		_look_pet(i - _who.size())
		return
	if not is_instance_valid(_who[i]):
		return
	var p: Person = _who[i]
	if p.kept or _way[i] == Way.KEPT:  # one let go since the gathering is on his way home: nothing may stop him
		return
	var fresh := p.elbow_left < 0.0  # he has just come into view: he is there already, nobody saw him get there
	match _way[i]:
		Way.FIXED:
			if _in_place(p):
				if p.elbow_to != Vector2.ZERO and (p.stand_face == Vector2.INF or p._still_t >= DRESS):  # one who has just been given a place steps onto it
					_mean(i, Vector2.ZERO, over(p.elbow, STEP))
			elif p.elbow_to != p.elbow:
				var homeward := p.homeward  # (held where he is, not given a place: one stopped on his way back stays so)
				_mean(i, p.elbow, CREEP)
				p.homeward = homeward
			p.elbow_left = 0.0
			p.elbow_gaze = -1
		Way.STANDS:
			_gaze(i, p)
			if fresh:
				p.elbow_left = SETTLE
			elif p.elbow_left <= 0.0:
				return
			_stands(i, p, INF if fresh else CREEP)
			p.elbow_left = maxf(p.elbow_left - _span, 0.0)
		Way.HOVERS:
			p.elbow_left = SETTLE
			_stands(i, p, INF if fresh else STEP * 45.0 * SLIP)
		Way.WALKS:
			p.elbow_left = SETTLE
			if p.elbow_free and not fresh and _left[i] == INF and _open(p.ground_pos, p.elbow):
				p.elbow_free = false  # nobody was in his way for the next two seconds: he looks every other time
				return
			_goes(i, p, fresh)


func _mean(i: int, to: Vector2, pace: float) -> void:
	_aside[i] = to
	_send(_who[i], to, pace)
	_soon[i] = _who[i].elbow.move_toward(to, pace * SOON) if pace != INF else to


## The step aside at which `p` is seen before the stall he goes to or stands at; none for anybody else. He stops a little short of the place
## itself, at the last bend of his route: that is made up for.
func _shows(p: Person) -> Vector2:
	if p.last_place != RoutineManager.Place.ERRAND or p.soldier or p.mind != Person.Mind.CALM or not _stalls.has(p.anchor):
		return Vector2.ZERO
	var stop := p.ground_pos
	if p._goal != Vector2.INF:
		stop = p._goal if p._path.is_empty() else p._path[-1]
	var short := p.anchor - stop
	if short.length_squared() > 0.16:
		return Vector2.ZERO
	return (_stalls[p.anchor] + Iso.ground_to_screen(short)).round()


## He stands. If he is on somebody who was there before him, he takes a free place beside them.
func _stands(i: int, p: Person, pace: float) -> void:
	_look_round(i, 0.0)
	var shows := _shows(p)
	if shows != Vector2.ZERO and _aside[i] != shows and _clash(shows) <= 0.0 and _open(p.ground_pos, shows):
		_mean(i, shows, pace)
	elif shows != Vector2.ZERO and _aside[i] == shows and _clash(shows) <= TIGHT * STAYING:
		pass  # he is on his way there
	elif p.elbow != _aside[i] and p.elbow_left >= SETTLE and _clash(p.elbow) <= TIGHT * STAYING:
		_mean(i, p.elbow, pace)  # he did not get to the place he meant to have, and here is as good
	elif _clash(_aside[i]) > TIGHT * STAYING:
		_mean(i, _free_place(i, p, p.ground_pos), pace)


## He goes. He keeps to the step aside he has as long as that takes him past everybody (and is free where he means to stay), else changes to
## the nearest that does. Back to his own line only when there is nobody about: so nobody dances.
func _goes(i: int, p: Person, fresh: bool) -> void:
	var go := _go[i]
	var stays := _left[i] != INF and p.stand_face == Vector2.INF  # (a man goes up to his place in a rank as he can, and dresses when he is there)
	var now := _aside[i]
	var goal := p._target if p._goal == Vector2.INF else p._goal
	var ahead := p._target if p._target.distance_squared_to(p.ground_pos) < 0.09 else p.ground_pos + (p._target - p.ground_pos).normalized() * 0.3
	if not fresh and not _open(p.ground_pos, p.elbow):  # a corner came between: in to his path, but on his feet
		_mean(i, now * 0.4 if _open(p.ground_pos, now * 0.4) else Vector2.ZERO, maxf(go.length(), CREEP))
		return
	_look_round(i, _left[i] if stays else minf(AHEAD, AHEAD_PX / maxf(go.length(), 1.0)))
	var want := now if _n > 0 or stays else _lane(p)
	var shows := _shows(p) if stays else Vector2.ZERO
	if shows != Vector2.ZERO and now != shows and _clash(shows) <= 0.0 and _open(goal, shows):
		want = shows
	var best := want
	p.elbow_free = true
	if (_n > 0 and _clash(want) > 0.0) or not _open(ahead, want) or (stays and not _open(goal, want)):
		var need := _body[i]
		p.elbow_free = false
		best = Vector2.ZERO
		var worth := _clash(best) + 0.15 * (p.elbow / need).length()
		var on := (go / need).normalized()
		var past := on.orthogonal() * need
		on *= need
		for k in SIDES.size() + 1:
			var c := now if k == 0 else now + past * SIDES[k - 1].x + on * SIDES[k - 1].y
			var far := (c / (need * REACH)).length()
			if far > 1.0:
				c /= far
			var cost := 0.15 * ((c - p.elbow) / need).length() + (0.1 if k > 0 else 0.0)
			if cost >= worth:
				continue
			cost += _clash(c)
			if cost < worth and _open(p.ground_pos, c) and _open(ahead, c) and (not stays or _open(goal, c)):
				worth = cost
				best = c
		if stays and worth > TIGHT * STAYING:
			best = _free_place(i, p, goal)
	if fresh:
		_mean(i, best, INF)
	elif best != now or p.elbow != best:
		_mean(i, best, _closing(i, p, best) if stays else maxf(over(best - p.elbow, p.walk_speed * SLIP), CREEP))


## The pace at which he is `to` when he arrives, if he can be at a slant.
func _closing(i: int, p: Person, to: Vector2) -> float:
	var most := over(to - p.elbow, p.walk_speed * CLOSE_IN)
	return clampf(p.elbow.distance_to(to) / maxf(_left[i], 0.2), minf(CREEP, most), maxf(most, CREEP))


## The best place about `goal` for one who stands there or comes there: free, near where he is, and not on the far side of everybody.
func _free_place(i: int, p: Person, goal: Vector2) -> Vector2:
	var need := _body[i]
	var from := _aside[i]
	var on := (_go[i] / need).normalized()
	var turn := float(p.stagger_key() % WAYS) * TAU / (WAYS * WAYS)  # not everybody the same twelve
	var best := from if _open(goal, from) else Vector2.ZERO
	var worth := _clash(best)
	var about := _shows(p)  # (another is there: beside him, rather than behind the awning)
	for ring in RINGS:
		for k in WAYS:
			var way := Vector2.from_angle(TAU * k / WAYS + turn) * ring
			var c := about + way * need
			var cost := 0.2 * ring + 0.35 * ((c - from) / need).length() + 0.2 * maxf(way.dot(on), 0.0)
			if cost >= worth:
				continue
			cost += _clash(c)
			if cost < worth and _open(goal, c):
				worth = cost
				best = c
	return best


## The line beside his route that a walker keeps, the same all his life; none on a battlefield.
func _lane(p: Person) -> Vector2:
	if not lanes:
		return Vector2.ZERO
	var key := p.stagger_key()
	return Vector2(fposmod(key * 0.618034, 1.0) * 2.0 - 1.0, fposmod(key * 0.754878, 1.0) * 2.0 - 1.0) * LANE


## Whether one can stand `aside` (pixels) of `ground`: never in a wall or the river.
func _open(ground: Vector2, aside: Vector2) -> bool:
	return aside == Vector2.ZERO or _crowd._grid == null or _crowd._grid.walkable(ground + Iso.screen_to_ground(aside))


## Fills the list of those `i` has to mind. One who stands minds those who stood there before him. One who goes minds everybody he may come
## near within `seconds`; and if he means to stay by then, those who are or will be there before him: of two, the later comer minds.
func _look_round(i: int, seconds: float) -> void:
	_n = 0
	var p: Person = _who[i]
	_from = p.elbow
	_drift = maxf(over(_go[i].orthogonal(), p.walk_speed * SLIP), CREEP)
	var at := _at[i]
	var go := _go[i]
	var body := _body[i]
	var stands := _way[i] != Way.WALKS
	var left := _left[i]
	var mid := at + go * (seconds * 0.75)
	var cx := floori(mid.x / CELL)
	var cy := floori(mid.y / CELL)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			var j := _first[(x & MASK) + (y & MASK) * (MASK + 1)]
			while j >= 0:
				var k := j
				j = _after[k]
				if k == i or _his(k, p):
					continue
				var goes := _way[k] == Way.WALKS
				var unit := UNIT if lanes else Vector2(2.0 / (body.x + _body[k].x), 2.0 / (body.y + _body[k].y))
				if stands:
					if not goes and (_way[k] == Way.FIXED or _way[k] == Way.KEPT or _stood[k] > _stood[i] or (_stood[k] == _stood[i] and k < i)):
						_near((at - _at[k] - _aside[k]) * unit, Vector2.ZERO, 0.0, 0.0, unit)
					continue
				var until := _left[k]
				_near((at - _at[k] - _soon[k]) * unit, (go - _go[k]) * unit, 0.0, minf(seconds, until), unit)
				if until < seconds:  # he will have come to a stand by then
					_near((at - _end[k] - _aside[k]) * unit, go * unit, until, seconds, unit)
				if left != INF and (not goes or until < left or (until == left and k < i)):
					_near((_end[i] - _end[k] - _aside[k]) * unit, Vector2.ZERO, 0.0, 0.0, unit)


## Notes one who is `off` now and closes by `closing` a second between the seconds `from` and `to`, if that can bring him near.
func _near(off: Vector2, closing: Vector2, from: float, to: float, unit: Vector2) -> void:
	var fast := closing.length_squared()
	if (off + closing * (clampf(-off.dot(closing) / fast, from, to) if fast > 0.0001 else from)).length_squared() > 7.0:
		return
	if _n == _n_off.size():
		var more := _n + 16
		_n_off.resize(more)
		_n_go.resize(more)
		_n_from.resize(more)
		_n_for.resize(more)
		_n_unit.resize(more)
	_n_off[_n] = off
	_n_go[_n] = closing
	_n_from[_n] = from
	_n_for[_n] = to
	_n_unit[_n] = unit
	_n += 1


## How much he would run into those about him with this step aside, as far as he can have taken it by then: for each, how far they would be
## into each other when they are nearest (0 to 1, and STAYING times that where he means to stay); what is far ahead counts less.
func _clash(aside: Vector2) -> float:
	var sum := 0.0
	var way := aside - _from
	var far := way.length()
	var rate := _drift / far if far > 0.5 else 9.0
	for k in _n:
		var off := _n_off[k] + aside * _n_unit[k]
		var time := _n_for[k]
		if time > 0.0:
			var closing := _n_go[k]
			var fast := closing.length_squared()
			var when := clampf(-off.dot(closing) / fast, _n_from[k], time) if fast > 0.0001 else _n_from[k]
			var got := maxf(when, 0.8) * rate
			if got < 1.0:  # he will not be there yet
				off -= way * (1.0 - got) * _n_unit[k]
			var gap := (off + closing * when).length_squared()
			if gap < PASSING * PASSING:
				sum += (1.0 - sqrt(gap) / PASSING) * (1.0 - 0.4 * when)
		else:
			var gap := off.length_squared()
			if gap < 0.95:
				sum += (1.0 - sqrt(gap)) * STAYING
	return sum


## Whom one who stands about looks at: a shopper the stall he came to (it is up and to the right of its place, TownLayout.anchors()), the
## others those who stand with them. In a town and on a calm day only: a guard looks where he is told to.
func _gaze(i: int, p: Person) -> void:
	if not lanes or p.soldier or p.mind != Person.Mind.CALM or p.elbow_moving or _stood[i] < GAZE_AFTER:
		p.elbow_gaze = -1
		return
	if p.elbow_gaze >= 0 and (_looks + i) % GAZE_EVERY != 0:
		return
	if p.last_place == RoutineManager.Place.ERRAND and not p.has_goal():
		p.elbow_gaze = PeopleArt.Facing.NE
		return
	var here := _at[i] + _aside[i]
	var to := Vector2.ZERO
	var cx := floori(here.x / CELL)
	var cy := floori(here.y / CELL)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			var j := _first[(x & MASK) + (y & MASK) * (MASK + 1)]
			while j >= 0:
				if j != i and j < _carts_from and _way[j] != Way.WALKS:
					var off := _at[j] + _aside[j] - here
					off.y *= 2.0
					var far := off.length()
					if far < COMPANY and far > 1.0:
						to += off / (far * far)
				j = _after[j]
	if to == Vector2.ZERO:
		p.elbow_gaze = -1
		return
	to = to.normalized()
	var shown := p.elbow_gaze if p.elbow_gaze >= 0 else p.drawn_facing()
	var right := to.x > 0.0 if absf(to.x) > GAZE_EDGE else shown % 2 == 0
	var back := to.y < 0.0 if absf(to.y) > GAZE_EDGE else shown >= PeopleArt.Facing.NE
	p.elbow_gaze = (PeopleArt.Facing.NE if right else PeopleArt.Facing.NW) if back else (PeopleArt.Facing.SE if right else PeopleArt.Facing.SW)


## Every pet that is on its way aside goes a little farther.
func _pets_go(delta: float) -> void:
	for a: Variant in _pets:
		if is_instance_valid(a) and a.elbow != a.elbow_to:
			a.step_aside(delta)


## A pet looks about it. It keeps the place it has while nobody hides it; when it walks and nobody is about it drifts back to its own line.
func _look_pet(k: int) -> void:
	if not is_instance_valid(_pets[k]):
		return
	var a: Animal = _pets[k]
	var at := Iso.ground_to_screen(a.ground_pos)
	var go := (at - a.elbow_at) / _span if a.elbow_at != Vector2.INF else Vector2.ZERO
	var fresh := a.elbow_at == Vector2.INF or go.length() > 400.0  # just come, or carried off by a power
	a.elbow_at = at
	if not a.is_alive() or a.state == Animal.State.TRANCE:
		a.elbow_to = a.elbow
		return
	if fresh:
		go = Vector2.ZERO
	var now := a.elbow_to
	var walks := go.length_squared() > 4.0
	if a.state == Animal.State.ATTACK or a.state == Animal.State.FLEE or (walks and now != Vector2.ZERO and _pet_clash(k, at, go, Vector2.ZERO) <= 0.0) \
			or not _open(a.ground_pos, now):
		now = Vector2.ZERO
	var worth := _pet_clash(k, at, go, now)
	if worth > TIGHT:
		var from := now
		for ring in PET_RINGS:
			for w in WAYS:
				var c := (Vector2.from_angle(TAU * w / WAYS) * ring * Vector2(1.0, 0.6)).round()
				var cost := PET_FAR * (c.length() + c.distance_to(a.elbow))
				if cost < worth:
					cost += _pet_clash(k, at, go, c)
					if cost < worth and _open(a.ground_pos, c) and _open(a.ground_pos, c * 0.5):
						worth = cost
						from = c
		now = from
	a.elbow_to = now
	if fresh:
		a.elbow = now
		a.sync_position()


## How much of pet `k`, drawn `aside` of `at`, somebody hides (0 to 1 for each). One that walks (`go`, pixels a second) counts only who hides
## it now and still a second later.
func _pet_clash(k: int, at: Vector2, go: Vector2, aside: Vector2) -> float:
	var sum := 0.0
	var here := at + aside
	var walks := go != Vector2.ZERO
	var cx := floori(here.x / CELL)
	var cy := floori(here.y / CELL)
	for y in range(cy - 1, cy + 2):
		for x in range(cx - 1, cx + 2):
			var j := _first[(x & MASK) + (y & MASK) * (MASK + 1)]
			while j >= 0:
				var goes := _way[j] == Way.WALKS
				if walks or not goes:
					var off := here - _at[j] - _aside[j]
					if not walks and not goes:
						sum += _hides(off)
					else:
						var by := go - _go[j]
						sum += minf(_hides(off + by * PET_SOON), _hides(off + by * PET_LATE))
				j = _after[j]
	for n in k:  # of two pets the later in the list minds
		var b: Variant = _pets[n]
		if is_instance_valid(b) and b.is_alive():
			var gap: float = ((here - Iso.ground_to_screen(b.ground_pos) - b.elbow_to) / PET_PET).length()
			sum += maxf(1.0 - gap, 0.0)
	return sum


## How much a person hides what is `off` pixels from his feet.
static func _hides(off: Vector2) -> float:
	return maxf(1.0 - maxf(absf(off.x) / PET.x, absf(off.y) / (PET.y if off.y < 0.0 else PET_BEFORE)), 0.0)
