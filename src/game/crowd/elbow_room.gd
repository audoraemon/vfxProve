class_name ElbowRoom
extends Node
const BPX105 := preload("res://src/core/bench_prof.gd")
## Keeps people from being drawn on top of each other. The town sends everybody who visits one stall, well or guard post to one and the
## same point, and all who walk one street along one line, so at any moment more than a quarter of them stood too close to tell apart, up to
## four on one spot. A few times a second this looks at everyone on the screen and draws those who are too close a little aside
## (DummyEnemy.elbow): who walks goes round who stands, and of two who stand the later comer shuffles over.
## Drawing only: where a person stands (ground_pos), what he thinks and what a power reaches are as they were. Whatever is drawn at a
## person's feet asks DummyEnemy.foot_px(), and what the player points at asks seen_ground().

## How near two people's feet may be drawn, sideways and in depth, in world pixels; the mounted and the great are larger.
const BODY := Vector2(14.0, 9.0)
const BODY_OF := {"halcyon_rider": Vector2(26.0, 13.0), "halcyon_rider_captain": Vector2(26.0, 13.0), "holy_knight": Vector2(26.0, 13.0),
	"champion": Vector2(18.0, 11.0)}
## Looks a second.
const HZ := 15.0
## How fast somebody is moved aside while he walks, and while he stands (he takes steps then), in pixels a second.
const WALK_SLIDE := 46.0
const STAND_SLIDE := 18.0
## The farthest anybody is drawn from where he stands, in his own bodies.
const REACH := 1.5
## Everybody who walks a street keeps a line of his own, up to this far beside the route.
const LANE := Vector2(7.0, 3.5)
## Within this many units of where he is going a walker comes in from his line.
const ARRIVING := 1.2
## How much of his step aside a walker takes back in a second when nobody is near.
const RETURN := 3.0
## No step aside is smaller than this many pixels: people are drawn on whole pixels.
const CREEP := 0.4
## Seconds one who stands may shuffle for; then he stays, even if it is still tight.
const SETTLE := 1.5
## Standing for longer than this is standing: a walker pauses for a tick at a waypoint.
const STILL := 0.15
## One who stands gives way a little to one side (radians), so that he works his way round a group and is not caught in the middle of it.
const TURN := 0.5
## One who stands does not bother to step aside for less than this many pixels.
const BOTHER := 0.6

const PLACE_BITS := 12
## How fast a step aside is drawn: how much of it is left after one look (e to the minus this).
const GLIDE := 2.0

enum Way { FIXED, STANDS, WALKS }

## Whether there is elbow room at all, and whether even headless or in a scripted run (only tests and dev tools set that).
static var enabled := true
static var forced := false

## Walkers keep lines of their own (LANE): in a town, not on a battlefield, where a rank is a rank.
var lanes := true

var _crowd: Crowd
var _owed := 0.0
var _who: Array = []
var _at := PackedVector2Array()
var _body := PackedVector2Array()
var _push := PackedVector2Array()
var _way := PackedByteArray()
## Whether anybody is too close to him.
var _close := PackedByteArray()
## Everyone down the screen: his depth in quarter pixels, above his place in the lists (the lowest PLACE_BITS).
var _down := PackedInt64Array()
var _deepest := 0.0
## The part of a look that is due (_process() does one a frame).
var _part := 0
var _span := 0.0
## Those whose step aside is being drawn.
var _gliding: Array = []


## Whether this run has elbow room: a person plays it, or --elbow-room asks for it; never with --no-elbow-room.
static func allowed(args: PackedStringArray) -> bool:
	return enabled and not "--no-elbow-room" in args and (forced or "--elbow-room" in args or TownTalk.played(args))


func setup(crowd: Crowd, in_town := true) -> ElbowRoom:
	_crowd = crowd
	lanes = in_town
	_part = 0
	return self


## A look is done in three parts, a frame each, so that no frame carries all of it.
func _process(delta: float) -> void:
	var t__ := BPX105.begin()
	_process__raw(delta)
	BPX105.add(&"p:elbow_room", t__)


func _process__raw(delta: float) -> void:
	_owed += delta
	if not _gliding.is_empty():
		_glide(1.0 - exp(-GLIDE * HZ * delta))
	if _part == 0:
		if _owed < 1.0 / HZ:
			return
		_span = minf(_owed, 0.2)
		_owed = 0.0
	if not _live():
		_part = 0
		return
	match _part:
		0:
			_gather()
		1:
			_compare()
		2:
			_move(_span)
	_part = (_part + 1) % 3


## One look at everyone, `delta` seconds after the last, all at once.
func step(delta: float) -> void:
	if _live():
		_gather()
		_compare()
		_move(delta)
		_glide(1.0)


## Everybody who steps aside goes on by `part` of what is left of the way, a little every frame, so that nobody hops.
func _glide(part: float) -> void:
	var n := 0
	for p: Variant in _gliding:
		if not is_instance_valid(p):
			continue
		var left: Vector2 = p.elbow_to - p.elbow
		if part >= 1.0 or left.length_squared() < CREEP * CREEP * 0.5:
			p.elbow = p.elbow_to
		else:
			p.elbow += left * part
			_gliding[n] = p
			n += 1
		p._sync_drawn()
	_gliding.resize(n)


## Sends `p` to be drawn `to` beside where he stands: gliding there, or at once.
func _send(p: Person, to: Vector2, at_once: bool) -> void:
	var on_his_way := p.elbow_to != p.elbow
	p.elbow_to = to
	if at_once:
		p.elbow = to
		p._sync_drawn()
	elif not on_his_way:
		_gliding.append(p)


func _live() -> bool:
	return is_instance_valid(_crowd) and _crowd._field != null and not _crowd.is_frozen()


## Everyone in the open and on the screen, from the top of it down. Those in a conversation, those who lie, sleep or are frozen, and those
## with a place of their own make nobody room: others go round them.
func _gather() -> void:
	_who.clear()
	_at.clear()
	_body.clear()
	_way.clear()
	_down.clear()
	_deepest = BODY.y
	for e: Variant in _crowd._field._enemies:
		if not is_instance_valid(e) or not e is Person:
			continue
		var p: Person = e
		if not p._seen:
			p.elbow_left = -1.0
			if p.elbow != Vector2.ZERO:  # nobody sees it: he is where he stands, and is asked anew when he comes into view
				p.sort_bias = p.stand_bias
				_send(p, Vector2.ZERO, true)
			continue
		if p.state != DummyEnemy.State.WANDER or p.inside or p.parked or not p.visible:
			continue
		var body := BODY
		if not lanes:  # the mounted and the great fight on the field alone
			body = BODY_OF.get(p._design_name, BODY)
			_deepest = maxf(_deepest, body.y)
		var g := p.ground_pos  # foot_px(), written out: this runs for everyone on the screen
		var at := Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0) + p.elbow + p.draw_shift
		_down.append((int(at.y * 4.0) << PLACE_BITS) + _who.size())
		_who.append(p)
		_at.append(at)
		_body.append(body)
		if p.talking or p._frozen > 0.0 or p._down_left > 0.0 or p._getup_left > 0.0 or p.mind == Person.Mind.ASLEEP or _in_place(p):
			_way.append(Way.FIXED)
		else:
			_way.append(Way.WALKS if p._still_t < STILL else Way.STANDS)
		if _who.size() >= 1 << PLACE_BITS:
			break
	_down.sort()


## How hard each pair that is too close pushes apart: each with those just below him on the screen, so a pair is met once.
func _compare() -> void:
	var n := _who.size()
	_push.resize(n)
	_push.fill(Vector2.ZERO)
	_close.resize(n)
	_close.fill(0)
	var mask := (1 << PLACE_BITS) - 1
	for k in n:
		var i := _down[k] & mask
		var at := _at[i]
		var wide := _body[i].x
		for m in range(k + 1, n):
			var j := _down[m] & mask
			var to := _at[j]
			if to.y - at.y >= _deepest:
				break
			if absf(to.x - at.x) < (wide + _body[j].x) * 0.5 and is_instance_valid(_who[i]) and is_instance_valid(_who[j]):
				_pair(i, j)


func _move(delta: float) -> void:
	for i in _who.size():
		if not is_instance_valid(_who[i]):
			continue
		if _way[i] == Way.STANDS and _close[i] == 0 and _who[i].elbow_left >= 0.0:
			continue
		if _way[i] != Way.FIXED:
			_settle(i, delta)
		elif _who[i].elbow != Vector2.ZERO and _in_place(_who[i]):
			_back(_who[i], delta)


## On a deck, in a rank, at a drill dummy, at an engine or under a load: his place is part of a picture. One who is still on his way to his
## place in a rank is not in it yet: a body of men comes up in a crowd.
func _in_place(p: Person) -> bool:
	return p.deck_of != null or (p.stand_face != Vector2.INF and p._still_t >= STILL) or (p.drill_face != Vector2.INF and p.anchor == p.post) \
		or p.crew_show_left > 0.0 or p.carry_left > 0.0


func _pair(i: int, j: int) -> void:
	if _way[i] == Way.FIXED and _way[j] == Way.FIXED:
		return
	var need := (_body[i] + _body[j]) * 0.5
	var off := (_at[i] - _at[j]) / need
	var gap := off.length()
	if gap >= 1.0:
		return
	_close[i] = 1
	_close[j] = 1
	var a: Person = _who[i]
	var b: Person = _who[j]
	var past := Vector2.ZERO
	if _way[i] == Way.WALKS:
		past = _aside(a, need)
	if past == Vector2.ZERO and _way[j] == Way.WALKS:
		past = _aside(b, need)
	var apart: Vector2
	if past != Vector2.ZERO:
		# On his way he passes to the side the other is not on, by a body's width; straight at him, always to the same hand.
		var side := off.dot(past)
		apart = past * (1.0 if side >= 0.0 else -1.0) * (1.0 - absf(side)) * need
	else:
		# On one spot there is no way between them: each pair has its own, always the same.
		var way := off / gap if gap > 0.04 else Vector2.from_angle(float((a.stagger_key() * 31 + b.stagger_key() * 17) % 64) * TAU / 64.0)
		apart = way * need * (1.0 - gap)
	var share := 0.5
	if _way[i] != _way[j]:
		share = 1.0 if _way[i] > _way[j] else 0.0
	elif _way[i] == Way.STANDS:
		# The later comer moves over; when he has shuffled long enough, the other.
		var first := a._still_t < b._still_t or (a._still_t == b._still_t and a.stagger_key() > b.stagger_key())
		if a.elbow_left == 0.0 or b.elbow_left == 0.0:
			first = b.elbow_left == 0.0
		share = 1.0 if first else 0.0
	_push[i] += apart * share
	_push[j] -= apart * (1.0 - share)


## Square to the way `p` walks, in bodies of the size `need`; zero for one who is about to arrive, who stops short instead.
func _aside(p: Person, need: Vector2) -> Vector2:
	if _arriving(p):
		return Vector2.ZERO
	return (Iso.ground_to_screen(p._target - p.ground_pos) / need).normalized().orthogonal()


func _arriving(p: Person) -> bool:
	return p._goal == Vector2.INF or p.ground_pos.distance_squared_to(p._goal) < ARRIVING * ARRIVING


## Moves one person's drawn place by what pushes him, no faster than he could step, onto open ground only.
func _settle(i: int, delta: float) -> void:
	var p: Person = _who[i]
	var push := _push[i]
	var fresh := p.elbow_left < 0.0  # he has just come into view: he is there already, nobody saw him get there
	var to := p.elbow
	if _way[i] == Way.WALKS:
		if fresh or _close[i] == 0:  # past them all: back to his own line
			var lane := _lane(p)
			to = lane if fresh else to.move_toward(lane, maxf(to.distance_to(lane) * minf(RETURN * delta, 1.0), CREEP))
		to += push if fresh else push.limit_length(WALK_SLIDE * delta)
		p.elbow_left = SETTLE
	else:
		if fresh:
			p.elbow_left = SETTLE
		if p.elbow_left <= 0.0 or push.length_squared() < BOTHER * BOTHER:
			return
		push = push.rotated(TURN)
		to += push if fresh else push.limit_length(STAND_SLIDE * delta)
		if not fresh:
			p.elbow_left = maxf(p.elbow_left - delta, 0.0)
	var far := (to / (_body[i] * REACH)).length()
	if far > 1.0:
		to /= far
	if to.distance_squared_to(p.elbow) < CREEP * CREEP * 0.5:
		return
	to = _onto_open(p, to, fresh, delta)
	if to == p.elbow:
		return
	_send(p, to, fresh)
	if _way[i] == Way.STANDS and not fresh:
		p.show_walk(2.0 / HZ)  # he takes the steps: nobody slides


## One who has just been given a place steps back onto it.
func _back(p: Person, delta: float) -> void:
	_send(p, p.elbow.move_toward(Vector2.ZERO, WALK_SLIDE * delta), false)
	if p._still_t >= STILL:
		p.show_walk(2.0 / HZ)


## The line beside his route that a walker keeps, the same all his life; none in place, on arrival or on a battlefield.
func _lane(p: Person) -> Vector2:
	if not lanes or _arriving(p):
		return Vector2.ZERO
	var key := p.stagger_key()
	return Vector2(fposmod(key * 0.618034, 1.0) * 2.0 - 1.0, fposmod(key * 0.754878, 1.0) * 2.0 - 1.0) * LANE


## `to`, or as much of it as keeps his feet on ground one can stand on: never into a wall or the river. Where even the place he is drawn at
## has closed (he walked on past a corner) he comes in to where he stands: at once with `at_once`, else in a few quick steps.
func _onto_open(p: Person, to: Vector2, at_once: bool, delta: float) -> Vector2:
	var grid := _crowd._grid
	if grid == null:
		return to
	var was := Vector2.ZERO if at_once else p.elbow
	for part: Vector2 in [to, Vector2(to.x, was.y), Vector2(was.x, to.y), was]:
		if grid.walkable(p.ground_pos + Iso.screen_to_ground(part)):
			return part
	return was.move_toward(Vector2.ZERO, WALK_SLIDE * 2.0 * delta)
