class_name HouseChores
extends Node
## Homes in use (docs/superpowers/specs/2026-12-29-homes-in-use.md): one who is at home with a yard beside them goes into it and does what it is for:
## tends the flowers or the beds, feeds the hens, hangs the washing, splits wood; and by day anyone at home may sweep before their painted
## door. By night only the hens and the wood. Only where no building hides them: many a yard lies behind the next house. They are borrowed from the
## town's talk as those who grieve are (Grief), and drawn walking there, at work and walking back, never far from where the rules have them.
## Shown only: it sets no goal, mind, stay or status, moves nobody, and draws every random number from its own generator. A power that picks people
## counts them at their true place (Person.aim_ground()), and whoever is frightened, called or sent away leaves the work at once.
## And so is a stall in the market: one whose work it is stands behind the counter instead of before it (Trades). `--sellers=off`: before it.
## `--chores=off`: people at home stand before their houses, as before.
## A free seat is such a place too (docs/superpowers/specs/2027-01-01-lively-town.md): one who has time, at home or out for the evening, sits down on a
## bench or at a table beside them, eats a little, and gets up when the day calls. `--seats=off`: the benches stay empty.

const NAME := &"chore"
## No spot in a yard is farther than this from where the one at work truly is, in units.
const REACH := 1.3
## One who lives within this of a yard may use it.
const LIVES_NEAR := 1.7
## They stay this long at least, or do not begin; a spot of work lasts this long, and a yard rests so long between two of them.
const STAY_LEFT := 13.0
const WORK := Vector2(3.6, 6.4)
const REST := Vector2(3.0, 14.0)
const SPOTS := 3
## Two spots of one work are this far apart; a yard is looked at in so many places for those where BODY, the one who works there, is in sight: no more
## than so many of these points (pixels from their feet) behind a building or a tree.
const APART := 0.2
const TRIES := 9
const BODY := [Vector2(0, -2), Vector2(0, -8), Vector2(0, -14), Vector2(-4, -8), Vector2(4, -8), Vector2(-3, -16), Vector2(3, -16)]
const HIDDEN := 1
const LOOK_EVERY := 0.4
## Units a second on the way about the yard, and a frightened one's back to their true place, over their own flight.
const PACE := 0.75
const FRIGHT := 3.4
## One at home drifts a little about their place; this much is still the same stay.
const DRIFT := 1.0
const SEED_OFFSET := 211
const NIGHT_KINDS := [HouseYards.HENS, HouseYards.FIREWOOD]
## The ground before a painted door, beside HouseYards' five kinds: so far along the wall from the door (the cat sits on the other side) and so far
## out; so many sweep at once in the whole town, and a doorstep stays clean so long.
const DOORSTEP := 100
const STEP_ALONG := Vector2(-0.85, -0.05)
const STEP_OUT := Vector2(0.16, 0.5)
const SWEEPERS := 5
const CLEAN := Vector2(10.0, 45.0)
## A place on a bench or at a table: how long one sits, and how long it is free then; where on a bench (a share of its run) and how far before its middle
## the feet are; and where at a table (its bench runs along x on the near side), in units from its middle.
const SEAT := 101
const SITS := Vector2(12.0, 34.0)
const FREE := Vector2(2.0, 16.0)
const ON_BENCH := [0.27, 0.73]
const BENCH_OUT := 0.12
const AT_TABLE := [Vector2(-0.2, 0.14), Vector2(0.06, 0.14)]
## The open side of a seat is this side of its middle.
const FROM_FRONT := 0.05
## One comes to a seat from further away than to a chore at home, and stays when this much is left of his time, back where he truly is before it ends;
## from behind he goes round its end, so far past it.
const SEAT_REACH := 1.9
const SEAT_STAY := 10.0
const UP_AGAIN := 1.5
const PAST_END := 0.3
const TABLE_HALF := 0.3
## The place behind a stall's counter: he sells there as long as his stay lasts, but for the last seconds of it, now at his wares and now with his hands
## still. He goes there from this near to its front.
const COUNTER := 102
const PACKS_UP := 4.0
const SERVES := Vector2(2.6, 5.5)
const RESTS := Vector2(1.6, 4.5)
const AT_STALL := 0.75
## Nobody sweeps this near to a thing that stands there.
const CLEAR := 0.3
## Nor this near to somebody else, in units.
const ROOM := 0.55
## Where one works in each yard, in shares of its length and its width: from, to, across (the first of these in sight); and the move they show.
const PLACES := {
	HouseYards.FLOWERS: [0.12, 0.90, [0.52, 0.86, 0.2], &"work"], HouseYards.BEDS: [0.12, 0.90, [0.56, 0.88, 0.2], &"work"], HouseYards.HENS: [0.38, 0.88, [0.5, 0.78, 0.26], &"work"],
	HouseYards.WASHING: [0.16, 0.86, [0.74, 0.88], &"work"], HouseYards.FIREWOOD: [0.64, 0.64, [0.58, 0.44], &"swing"],
	DOORSTEP: [0.1, 0.9, [0.5], &"work"], SEAT: [0.0, 0.0, [0.0], &"sit"], COUNTER: [0.0, 0.0, [0.0], &"work"]}
## The moves in which the axe and the broom are drawn in the hands: they go to those who have them. In the old art (`-- --sprites=today`) nobody has, and
## the tool is painted over the move of PLACES (Bits).
const WITH_TOOL := {HouseYards.FIREWOOD: [&"chop"], DOORSTEP: [&"sweep", &"trade"]}
## What those do there who are drawn in it (PeopleArt.act_of()): the farmer's wife throws the hens their corn.
const ACTS := {HouseYards.HENS: &"feed"}
## A blow of the axe every so many seconds, and when in it the wood flies.
const BLOW := 1.5
const SPLITS := 0.42
const CHOP_SPLITS := 0.5

## Who may come, by where the day has them now (RoutineManager.Place); at home, where nothing is said.
const OPEN_TO := {SEAT: [RoutineManager.Place.HOME, RoutineManager.Place.LEISURE], COUNTER: [RoutineManager.Place.WORK]}

enum { GOING, WORKING, LEAVING }


class Yard:
	var rect: Rect2
	var kind := 0
	var long_x := true
	var wait := 0.0
	## The house whose doorstep it is (it may be gone), or null.
	var house: Variant = null
	## Where one may work in plain sight.
	var open := PackedVector2Array()
	## Those who live near (they may be freed), and the one at work here.
	var kin: Array = []
	var one: Worker = null
	## A seat: the way one who sits there looks (PeopleArt.Facing), and the open side of it.
	var face := 0
	var out := Vector2.ZERO

	func point(u: float, v: float) -> Vector2:
		return rect.position + (Vector2(u, v) if long_x else Vector2(v, u)) * rect.size


class Worker:
	## Untyped: they may be freed.
	var person: Variant
	var id := 0
	var yard: Yard
	var spots := PackedVector2Array()
	## The turns still to take on the way (round a stall, there and back).
	var way := PackedVector2Array()
	var at := Vector2.ZERO
	var stood := Vector2.ZERO
	var phase := GOING
	var time := 0.0
	var blow := 0.0
	## At the counter: at the wares, not with the hands still.
	var busy := false
	var bits: Bits


## What one at work has in their hands: grain that flies to the hens; the axe, and the chips from under it; the broom, and its dust. In the world,
## just before them.
class Bits extends Node2D:
	const LIFE := 0.55
	## The axe as the arms go through the blow: [until, the hand, the end of the haft], in pixels from their feet, for one turned to the right.
	const AXE := [[0.2, Vector2(3, -7), Vector2(5, -15)], [0.36, Vector2(-5, -9), Vector2(-9, -16)], [0.62, Vector2(6, -9), Vector2(11, -3)], [9.0, Vector2(3, -7), Vector2(5, -15)]]
	## The broom the same way: [until, the end of the stick, the twigs].
	const BROOM := [[0.4, Vector2(2, -13), Vector2(10, -4)], [0.75, Vector2(3, -13), Vector2(6, -4)], [1.15, Vector2(2, -13), Vector2(10, -4)], [9.0, Vector2(3, -13), Vector2(6, -4)]]
	const LINE := Color("1f1716")
	var kind := 0
	var out := 1.0
	var t := 9.0
	## The feet of the one at work, from here.
	var feet := Vector2.ZERO
	## As the one at work is drawn over a house they stand before, by a later place in the order (Person.sort_bias), so is this.
	var bias := 0.0:
		set(to):
			if to != bias:
				position.y += to - bias
				bias = to
				queue_redraw()
	## The pose of the axe or the broom; -1: none in hand.
	var pose := -1

	func _process(delta: float) -> void:
		if t < LIFE:
			t += delta
			queue_redraw()

	func throw() -> void:
		t = 0.0
		queue_redraw()

	func _poses() -> Array:
		return BROOM if kind == DOORSTEP else AXE

	## The axe or the broom `blow` seconds into the blow; under 0: laid down.
	func hold(blow: float) -> void:
		var now := -1
		if blow >= 0.0:
			now = 0
			while blow >= _poses()[now][0]:
				now += 1
		if now != pose:
			pose = now
			queue_redraw()

	func _tool() -> void:
		var turn := Vector2(out, 1.0)
		var hand: Vector2 = feet + _poses()[pose][1] * turn
		var end: Vector2 = feet + _poses()[pose][2] * turn
		var haft := PackedVector2Array()
		var n := int(maxf(absf(end.x - hand.x), absf(end.y - hand.y)))
		for i in n + 1:
			haft.append(hand.lerp(end, float(i) / n).round())
		if kind == DOORSTEP:
			_broom(haft, haft[n])
			return
		var blade := Rect2(haft[n] + Vector2(0.0 if out > 0.0 else -2.0, -1.0), Vector2(3.0, 3.0))
		for p in haft:
			draw_rect(Rect2(p, Vector2.ONE).grow(1.0), LINE)
		draw_rect(blade.grow(1.0), LINE)
		for p in haft:
			draw_rect(Rect2(p, Vector2.ONE), Color("a5733c"))
		draw_rect(blade, Color("8d939b"))
		draw_rect(Rect2(blade.position, Vector2(3.0, 1.0)), Color("c9ced3"))

	## A stick, and a bundle of twigs bound to its end that spreads to the ground.
	func _broom(haft: PackedVector2Array, end: Vector2) -> void:
		for p in haft:
			draw_rect(Rect2(p - Vector2(1.0, 0.0), Vector2(3.0, 1.0)), LINE)
		for row in 4:
			var wide := 1.0 + ceilf(row * 0.7)
			draw_rect(Rect2(end + Vector2(-wide - 1.0 + out * row * 0.5, row).round(), Vector2(wide * 2.0 + 2.0, 1.0)), LINE)
		for p in haft:
			draw_rect(Rect2(p, Vector2.ONE), Color("c08a4c"))
		for row in 4:
			var wide := 1.0 + ceilf(row * 0.7)
			for i in int(wide * 2.0):
				var c := Color("8c3b2c") if row == 0 else (Color("d9b45a") if (i + row) % 2 == 0 else Color("a87f36"))
				draw_rect(Rect2(end + Vector2(-wide + i + out * row * 0.5, row).round(), Vector2.ONE), c)

	func _draw() -> void:
		draw_set_transform(Vector2(0.0, -bias))
		if pose >= 0:
			_tool()
		if t >= LIFE:
			return
		var k := t / LIFE
		if kind == DOORSTEP:
			for i in 3:
				draw_rect(Rect2((feet + Vector2(out * (9.0 + (3.0 + 2.0 * i) * k), -1.0 - i * 2.0 * k)).round(), Vector2(2.0, 1.0)), Color(0.79, 0.72, 0.58, 0.7 * (1.0 - k)))
			return
		for i in (5 if kind == HouseYards.HENS else 4):
			var far := (5.0 + 3.1 * i) * k
			var up := 9.0 + (6.0 + (i * 7) % 5) * k - 22.0 * k * k
			if kind == HouseYards.FIREWOOD:
				up -= 4.0
				far = (3.0 + 2.6 * i) * k * (1.0 if i % 2 == 0 else -0.8)
			var c := Color("e0b85c") if kind == HouseYards.HENS else (Color("daba88") if i % 2 == 0 else Color("a5733c"))
			draw_rect(Rect2((Vector2(out * (far + 3.0), -maxf(up, 0.0) + far * 0.25)).round(), Vector2(1.0 if i % 3 else 2.0, 1.0)), c)


static var _on := -1
static var _seats := -1
static var _sellers := -1

var _town: TownTalk
var _crowd: Crowd
var _mission: MissionTalk
var _homes: Town
var _world: Node
var _night := false
var _rng := RandomNumberGenerator.new()
var _yards: Array[Yard] = []
var _workers: Array[Worker] = []
## Frightened ones still drawn a little beside themselves: [person].
var _fleeing: Array = []
var _look := 0.0
## Works begun tonight.
var begun := 0


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--chores=off" in OS.get_cmdline_user_args() else 1
	return _on == 1 and HouseYards.on() and HouseLife.on


static func seats_on() -> bool:
	if _seats < 0:
		_seats = 0 if "--seats=off" in OS.get_cmdline_user_args() else 1
	return _seats == 1 and PeopleArt.hd


static func sellers_on() -> bool:
	if _sellers < 0:
		_sellers = 0 if "--sellers=off" in OS.get_cmdline_user_args() else 1
	return _sellers == 1 and PeopleArt.hd


func setup(town: TownTalk, crowd: Crowd, mission: MissionTalk, in_town: Town, world: Node, seed_value: int) -> HouseChores:
	_town = town
	_crowd = crowd
	_mission = mission
	_homes = in_town
	_world = world
	_night = in_town.look == Town.Look.NIGHT
	_rng.seed = seed_value + SEED_OFFSET
	town.taken_over.connect(_on_taken_over)
	for g in City.current().gardens():
		var y := Yard.new()
		y.rect = g
		y.kind = HouseYards.kind_at(g.position)
		y.long_x = g.size.x >= g.size.y
		y.wait = _rng.randf_range(0.0, REST.y)
		if _night and not y.kind in NIGHT_KINDS:
			continue
		var place: Array = PLACES[y.kind]
		for i in (TRIES if place[1] > place[0] else 1):
			for across: float in place[2]:
				var at := y.point(lerpf(place[0], place[1], i / (TRIES - 1.0)), across)
				if in_sight(at, crowd._env):
					y.open.append(at)
					break
		if y.open.is_empty():
			continue
		_find_kin(y)
		_yards.append(y)
	if not _night and HouseDoors.on():
		_add_doorsteps()
	if seats_on():
		_add_seats()
	if sellers_on():
		_add_counters()
	return self


## The place behind the counter of every stall of the market that is in plain sight.
func _add_counters() -> void:
	for s in _crowd._env.structures():
		if not Trades.has_counter(s) or not in_sight(Trades.spot(s), _crowd._env):
			continue
		var y := Yard.new()
		y.kind = COUNTER
		y.house = s
		y.face = PeopleArt.Facing.SW
		y.rect = Rect2(Trades.spot(s), Vector2.ZERO)
		y.wait = _rng.randf_range(0.0, FREE.x)
		y.open.append(Trades.spot(s))
		_yards.append(y)


## The places to sit in this town, those in plain sight: two on every bench, two at every table.
func _add_seats() -> void:
	for d in _homes.standing():
		if not is_instance_valid(d) or not d.kind in [Decor.Kind.BENCH, Decor.Kind.TABLE]:
			continue
		var along_y := absf(d.size.y) > absf(d.size.x)
		for i in 2:
			var y := Yard.new()
			y.kind = SEAT
			y.house = d
			var at := d.at
			if d.kind == Decor.Kind.BENCH:
				y.out = Vector2.RIGHT if along_y else Vector2.DOWN
				y.face = PeopleArt.Facing.SE if along_y else PeopleArt.Facing.SW
				at += d.size * ON_BENCH[i] + y.out * BENCH_OUT
			else:
				y.out = Vector2.DOWN
				y.face = PeopleArt.Facing.NE
				at += AT_TABLE[i]
			if not in_sight(at, _crowd._env):
				continue
			y.rect = Rect2(at, Vector2.ZERO)
			y.wait = _rng.randf_range(0.0, FREE.x)
			y.open.append(at)
			_yards.append(y)


## Whether nothing hides one who stands at `at`, by the pictures of what stands before them (HomeView.hides()).
static func in_sight(at: Vector2, env: EnvironmentField) -> bool:
	var feet := Iso.ground_to_screen(at)
	var half := Grief._cover_reach(env) * 0.5
	var hid := 0
	var before: Array[Structure] = []
	for s in env.near(at + Vector2(half - 0.5, half - 0.5), half + 0.5):
		if not s.destroyed and not s.walkable and at.x < s.footprint.end.x and at.y < s.footprint.end.y and not s.footprint.has_point(at):
			before.append(s)
	for p: Vector2 in BODY:
		if before.any(func(s: Structure) -> bool: return HomeView.hides(s, feet + p)):
			hid += 1
	return hid <= HIDDEN and _orderly(at, env)


## Whether one place in the drawing order puts them before all they stand before and behind all they stand behind (Person.sort_bias_for() finds it).
static func _orderly(at: Vector2, env: EnvironmentField) -> bool:
	var me := Rect2(Iso.ground_to_screen(at) + Person.SPRITE_BOX.position, Person.SPRITE_BOX.size)
	var after := -INF
	var ahead := INF
	for s in env.near(at, Person.SORT_REACH + 1.0):
		if s.destroyed or s.walkable or s.footprint.has_point(at) or not Person._screen_box(s.footprint, s.height).intersects(me):
			continue
		if at.x >= s.footprint.end.x or at.y >= s.footprint.end.y:
			after = maxf(after, s.base_position().y + 1.0)
		else:
			ahead = minf(ahead, s.base_position().y - 1.0)
	return after <= ahead


## The doorsteps that can be swept in plain sight, clear of all that stands before the house.
func _add_doorsteps() -> void:
	var things := PackedVector2Array()
	for d in _homes.standing():
		things.append(d.at)
	for s in _crowd._env.structures():
		if s.kind != Structure.Kind.HOUSE or s.destroyed:
			continue
		var h := s.footprint
		var y := Yard.new()
		y.kind = DOORSTEP
		y.house = s
		y.long_x = not HouseDoors.in_side(h)
		var door := HouseDoors.at(h)
		var out := HouseDoors.outward(h)
		var along := Vector2(1.0, 0.0) if y.long_x else Vector2(0.0, 1.0)
		y.rect = Rect2(door + along * STEP_ALONG.x + out * STEP_OUT.x, along * (STEP_ALONG.y - STEP_ALONG.x) + out * (STEP_OUT.y - STEP_OUT.x))
		y.wait = _rng.randf_range(0.0, CLEAN.y)
		var place: Array = PLACES[DOORSTEP]
		for i in TRIES:
			var at := y.point(lerpf(place[0], place[1], i / (TRIES - 1.0)), place[2][0])
			var free := in_sight(at, _crowd._env)
			for o in _crowd._env.near(at, 0.2):
				free = free and not o.footprint.grow(0.1).has_point(at)
			for t in things:
				free = free and t.distance_to(at) > CLEAR
			if free:
				y.open.append(at)
		if y.open.is_empty():
			continue
		_find_kin(y)
		_yards.append(y)


func _find_kin(y: Yard) -> void:
	for p in _crowd.citizens:
		if is_instance_valid(p) and p.profile != null and not p.is_child() \
				and p.profile.home.distance_to(p.profile.home.clamp(y.rect.position, y.rect.end)) <= LIVES_NEAR:
			y.kin.append(p)


## The places to sit, and those who sit now.
func seats() -> Array[Yard]:
	return _yards.filter(func(y: Yard) -> bool: return y.kind == SEAT)


## The counters of this town's market, and those who sell now.
func counters() -> Array[Yard]:
	return _yards.filter(func(y: Yard) -> bool: return y.kind == COUNTER)


func selling() -> int:
	return _workers.filter(func(w: Worker) -> bool: return w.yard.kind == COUNTER and w.phase == WORKING).size()


func seated() -> int:
	return _workers.filter(func(w: Worker) -> bool: return w.yard.kind == SEAT and w.phase == WORKING).size()


## Those sweeping now.
func sweeping() -> int:
	return _workers.filter(func(w: Worker) -> bool: return w.yard.kind == DOORSTEP).size()


## Ends every work at once: they are drawn where they are, and given back.
func clear() -> void:
	for w in _workers.duplicate():
		_end(w)
		if is_instance_valid(w.person) and not w.person.kept:
			w.person.come_from(Vector2.ZERO)
	for p: Variant in _fleeing:
		if is_instance_valid(p):
			p.come_from(Vector2.ZERO)
	_fleeing.clear()


func leave_town() -> void:
	clear()
	if is_instance_valid(_town) and _town.taken_over.is_connected(_on_taken_over):
		_town.taken_over.disconnect(_on_taken_over)
	_town = null
	_crowd = null
	_mission = null
	_yards.clear()


func _exit_tree() -> void:
	clear()


## Those at work now.
func at_work() -> int:
	return _workers.size()


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if not is_instance_valid(_crowd) or not is_instance_valid(_town):
		return
	_look += delta
	if _look >= LOOK_EVERY:
		for y in _yards:
			if y.one == null:
				y.wait -= _look
				if y.wait <= 0.0:
					_seek(y)
		_look = 0.0
	for w in _workers.duplicate():
		_go_on(w, delta)
	for i in range(_fleeing.size() - 1, -1, -1):
		var p: Variant = _fleeing[i]
		if not is_instance_valid(p) or p.kept or p.is_down() or p.is_frozen() or p.state != DummyEnemy.State.WANDER or p.inside or p.elbow.length_squared() < 1.0:
			if is_instance_valid(p) and not p.kept:
				p.come_from(Vector2.ZERO)
			_fleeing.remove_at(i)
			continue
		p.come_from(p.elbow.move_toward(Vector2.ZERO, FRIGHT * 36.0 * delta))


## Whether `p` has nothing else to do and nobody needs them.
func _free(p: Person, places := [RoutineManager.Place.HOME]) -> bool:
	return p.is_alive() and Grief._at_rest(p) and p.mind == Person.Mind.CALM and not p.inside \
		and p.last_place in places \
		and not p.parked and not p.soldier and p.sick_left <= 0.0 and not p.talking and not p.kept and not p.homeward and not p.held_by_god()


func _seek(y: Yard) -> void:
	y.wait = _rng.randf_range(0.8, 2.5)
	if _crowd.alarms.stage >= AlarmManager.Stage.LOCAL_EMERGENCY or _spoilt(y) or (y.kind == DOORSTEP and sweeping() >= SWEEPERS):
		return
	var places := _open_to(y)
	var stay := SEAT_STAY if y.kind == SEAT else STAY_LEFT
	for p: Variant in _crowd.citizens if y.kind >= SEAT else y.kin:
		if not is_instance_valid(p) or (y.kind == SEAT and not _beside(y, p)) or (y.kind == COUNTER and not _sells(y, p)):
			continue
		if not _free(p, places) or p.stay_left < stay or not fits(y.kind, p):
			continue
		var id: int = p.get_instance_id()
		if _town.lent_to(id) != &"" or _town.has_tag(p) or _town._mourned_near(p) or (is_instance_valid(_mission) and _mission.is_named(id)):
			continue
		if _crowd.routine != null and _crowd.routine.may_go_in(p):
			continue
		if y.kind == SEAT and not can_sit(p, y.face):
			continue
		if y.kind == SEAT and not _clear_way(p.ground_pos, _round(y, p.ground_pos), y.open[0]):
			continue
		var spots := _spots(y, p.ground_pos)
		if y.kind == DOORSTEP:
			spots = _with_room(spots, p)
		if spots.is_empty() or _crowd.held_by_mission(p):
			continue
		_begin(y, p, spots)
		return


## Where the day must have one for a yard like `y`: who buys at the market eats at its tables too.
static func _open_to(y: Yard) -> Array:
	var places: Array = OPEN_TO.get(y.kind, [RoutineManager.Place.HOME])
	return places + [RoutineManager.Place.ERRAND] if y.kind == SEAT and is_instance_valid(y.house) and y.house.kind == Decor.Kind.TABLE else places


## Whether `p` is near the seat.
static func _beside(y: Yard, p: Person) -> bool:
	return p.ground_pos.distance_squared_to(y.open[0]) <= SEAT_REACH * SEAT_REACH


## The turns on the way from `from` to the seat `y`: none on its open side, else round the nearer end of the bench or table.
static func _round(y: Yard, from: Vector2) -> PackedVector2Array:
	if (from - y.open[0]).dot(y.out) >= -FROM_FRONT:
		return PackedVector2Array()
	var table: bool = y.house.kind == Decor.Kind.TABLE
	var along := Vector2(y.out.y, y.out.x)
	var half := TABLE_HALF if table else absf((y.house.size as Vector2).dot(along)) * 0.5
	var middle: Vector2 = y.house.at if table else y.house.at + y.house.size * 0.5
	var end := middle + along * (half + PAST_END) * (1.0 if (from - middle).dot(along) >= 0.0 else -1.0)
	return PackedVector2Array([end - y.out * 0.1, end + y.out * absf((y.open[0] - middle).dot(y.out))])


## Whether nothing stands in the way from `from` by `turns` to `to`.
func _clear_way(from: Vector2, turns: PackedVector2Array, to: Vector2) -> bool:
	var at := from
	for next: Vector2 in turns + PackedVector2Array([to]):
		var n := ceili(at.distance_to(next) / 0.2)
		for i in n:
			if _crowd._env.blocked(at.lerp(next, float(i + 1) / n), 0.05):
				return false
		at = next
	return true


## Whether `p` stands before the stall because it is their work.
static func _sells(y: Yard, p: Person) -> bool:
	return p.last_place == RoutineManager.Place.WORK and not p.is_child() and is_instance_valid(y.house) \
		and p.ground_pos.distance_squared_to(Trades.front(y.house)) <= AT_STALL * AT_STALL


## Whether `p` is drawn sitting that way: a few have no picture from behind, and a child none at all.
static func can_sit(p: Person, face: int) -> bool:
	return PeopleArt.has_anim(p._design(), Person.SIT_ANIM, face)


## The move (PeopleArt.ANIMS) in which `p` holds the tool of a yard of `kind`, or -1. (The bell keeper's own trade is his broom.)
static func with_tool(kind: int, p: Person) -> int:
	for move: StringName in WITH_TOOL.get(kind, []):
		var i := PeopleArt.ANIMS.find(move)
		if PeopleArt.has_anim(p._design(), i) and (move != &"trade" or PeopleArt.plain(p._design()) == "bellkeeper"):
			return i
	return -1


## Whether the work of a yard of `kind` is for `p`: any but that with a tool, which is for those drawn with it.
static func fits(kind: int, p: Person) -> bool:
	return not PeopleArt.hd or not WITH_TOOL.has(kind) or with_tool(kind, p) >= 0


func _spoilt(y: Yard) -> bool:
	if y.kind == SEAT:
		return not is_instance_valid(y.house) or not y.house.visible
	if y.kind == DOORSTEP or y.kind == COUNTER:
		return not is_instance_valid(y.house) or y.house.destroyed or _crowd.fires.is_burning(y.house)
	return is_instance_valid(_homes) and _homes.marks != null and _homes.marks.how(y.rect) != HouseMarks.How.WHOLE


## The spots in `y` one who truly stands at `from` works at, of those in plain sight and within REACH: the nearest, then on along the yard.
func _spots(y: Yard, from: Vector2) -> PackedVector2Array:
	var near: Array = []
	for g in y.open:
		if y.kind == SEAT or g.distance_to(from) <= REACH:
			near.append(g)
	near.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	var out := PackedVector2Array()
	for g: Vector2 in near:
		if out.size() < SPOTS and (out.is_empty() or out[-1].distance_to(g) >= APART):
			out.append(g)
	return out


## Those of `spots` where nobody but `p` stands.
func _with_room(spots: PackedVector2Array, p: Person) -> PackedVector2Array:
	var out := spots.duplicate()
	for o in _crowd.citizens:
		if out.is_empty():
			break
		if not is_instance_valid(o) or o == p or o.inside or not o.is_alive():
			continue
		var at := o.seen_ground()
		for i in range(out.size() - 1, -1, -1):
			if out[i].distance_squared_to(at) < ROOM * ROOM:
				out.remove_at(i)
	return out


func _begin(y: Yard, p: Person, spots: PackedVector2Array) -> void:
	var w := Worker.new()
	w.person = p
	w.id = p.get_instance_id()
	w.yard = y
	w.spots = spots
	w.at = p.seen_ground()
	w.stood = p.ground_pos
	if y.kind == COUNTER:
		w.way = Trades.way(y.house)
	elif y.kind == SEAT:
		w.way = _round(y, p.ground_pos)
	if (y.kind in NIGHT_KINDS or y.kind == DOORSTEP) and is_instance_valid(_world):
		w.bits = Bits.new()
		w.bits.kind = y.kind
		_world.add_child(w.bits)
	y.one = w
	_workers.append(w)
	_town.lend(p, NAME)
	begun += 1


## The way one at work is turned: along the yard toward its near end, or, at the washing, to the line.
static func _face(y: Yard) -> int:
	if y.kind >= SEAT:
		return y.face
	if y.kind == HouseYards.WASHING:
		return PeopleArt.Facing.NE if y.long_x else PeopleArt.Facing.NW
	return PeopleArt.Facing.SE if y.long_x else PeopleArt.Facing.SW


func _go_on(w: Worker, delta: float) -> void:
	var p: Variant = w.person
	if not is_instance_valid(p):
		_end(w)
		return
	if not Grief._at_rest(p) or p.mind != Person.Mind.CALM or not p.is_alive() or p.inside or p.parked or p.held_by_god() \
			or p.ground_pos.distance_to(w.stood) > DRIFT or _town.lent_to(w.id) != NAME or _spoilt(w.yard):
		_end(w)
		return
	if w.phase == WORKING:
		w.time -= delta
		p.keep_at(w.at, _face(w.yard))
		if w.bits != null:
			w.bits.bias = p.sort_bias
		_work(w, p, delta)
		if w.time <= 0.0:
			p.act_off()
			if w.yard.kind == COUNTER:
				w.way = Trades.way(w.yard.house)
				w.way.reverse()
			elif w.yard.kind == SEAT:
				w.way = _round(w.yard, p.ground_pos)
				w.way.reverse()
			w.phase = GOING if not w.spots.is_empty() and p.stay_left > WORK.y + 2.0 else LEAVING
		return
	var to: Vector2 = w.way[0] if not w.way.is_empty() else (w.spots[0] if w.phase == GOING else p.ground_pos)
	var was := w.at
	w.at = w.at.move_toward(to, PACE * delta)
	var d := Iso.ground_to_screen(w.at) - Iso.ground_to_screen(was)
	p.keep_at(w.at, HouseDoors.facing(d) if d.length_squared() > 0.0001 else _face(w.yard))
	p.show_walk(0.1)
	if w.yard.kind == COUNTER:
		p.serve(w.yard.house if w.yard.house.footprint.has_point(w.at) else null)
	if w.at.distance_to(to) > 0.02:
		return
	if not w.way.is_empty():
		w.way.remove_at(0)
		return
	if w.phase == LEAVING:
		_end(w)
		return
	w.spots.remove_at(0)
	w.phase = WORKING
	w.time = _rng.randf_range(WORK.x, WORK.y) if w.yard.kind != SEAT else _rng.randf_range(SITS.x, SITS.y)
	if w.yard.kind == COUNTER:
		w.time = maxf(p.stay_left - PACKS_UP, 1.0)
	elif w.yard.kind == SEAT:
		w.time = clampf(p.stay_left - w.at.distance_to(p.ground_pos) / PACE - UP_AGAIN, 2.0, w.time)
	w.blow = 0.0
	if w.bits != null:
		var ahead := Vector2(0.16, 0.0) if w.yard.long_x else Vector2(0.0, 0.16)
		var foot := Iso.ground_to_screen(w.at + ahead).round() + Vector2(0.0, 0.5)
		w.bits.position = foot + Vector2(0.0, w.bits.bias)
		w.bits.feet = (Iso.ground_to_screen(w.at) - foot).round()
		w.bits.out = 1.0 if w.yard.long_x else -1.0


## The move of the work, begun anew where it plays once, and what flies from it.
func _work(w: Worker, p: Person, delta: float) -> void:
	if w.yard.kind == COUNTER:
		w.blow -= delta
		if w.blow <= 0.0:
			w.busy = not w.busy
			var span := SERVES if w.busy else RESTS
			w.blow = _rng.randf_range(span.x, span.y)
		if w.busy:
			p.act_on(_selling(p))
		else:
			p.act_off()
		return
	var held := with_tool(w.yard.kind, p)
	var move: int = held if held >= 0 else PeopleArt.ANIMS.find(PLACES[w.yard.kind][3])
	var splits := CHOP_SPLITS if held >= 0 else SPLITS
	var was := w.blow
	w.blow = fmod(w.blow + delta, BLOW)
	if w.yard.kind != HouseYards.FIREWOOD:
		if not (StreetLife.on() and ACTS.has(w.yard.kind) and p.perform(ACTS[w.yard.kind])):
			p.act_on(move)
		if w.bits != null and w.yard.kind == DOORSTEP and held < 0:
			w.bits.hold(w.blow if w.time > 0.0 else -1.0)
		if w.bits != null and w.blow < was:
			w.bits.throw()
		return
	if w.blow < was:
		p.act_off()  # from its first frame again
	p.act_on(move)
	if w.bits == null:
		return
	if held < 0:
		w.bits.hold(w.blow if w.time > 0.0 else -1.0)
	if was < splits and w.blow >= splits:
		w.bits.throw()


## The move of one who sells: a merchant's own, anybody else's hands among the wares.
static func _selling(p: Person) -> int:
	var own := PeopleArt.ANIMS.find(&"trade")
	return own if p.profile != null and p.profile.role == CitizenProfile.Role.MERCHANT and PeopleArt.has_anim(p._design(), own) else PeopleArt.ANIMS.find(&"work")


## `w` is done, or called away: drawn walking the last bit home, or, in a fright, back at themselves within a few steps of their flight.
func _end(w: Worker) -> void:
	_workers.erase(w)
	w.yard.one = null
	var rest := CLEAN if w.yard.kind == DOORSTEP else (FREE if w.yard.kind == SEAT else REST)
	w.yard.wait = _rng.randf_range(rest.x, rest.y)
	if w.bits != null:
		w.bits.queue_free()
		w.bits = null
	if is_instance_valid(_town):
		_town.take_back(w.id, NAME)
	var p: Variant = w.person
	if not is_instance_valid(p):
		return
	p.act_off()
	p.serve(null)
	if p.kept and p.mind != Person.Mind.CALM and p.state == DummyEnemy.State.WANDER and not p.is_down() and not p.is_frozen() and not p.inside:
		p.kept = false
		p.elbow_face = -1
		p.homeward = true
		_fleeing.append(p)
		return
	p.let_go()


func _on_taken_over(id: int, from: StringName) -> void:
	if from != NAME:
		return
	for w in _workers.duplicate():
		if w.id == id:
			_end(w)
