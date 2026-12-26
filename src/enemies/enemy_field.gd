class_name EnemyField
extends Node
const BPFenemy_field := preload("res://src/core/bench_prof.gd")
## Registry of enemies with ground-space queries. Effects touch enemies only through this.

signal enemy_killed(enemy: DummyEnemy, kind: StringName)
## A blow landed on a person (Person.hurt()), for its sound; nothing in the simulation listens.
signal enemy_struck(enemy: DummyEnemy, by: DummyEnemy)

var bounds := Rect2(-6.5, -6.5, 13, 13)
var env: EnvironmentField
var lights: LightField
var look := DummyEnemy.Look.TROOPER

var _enemies: Array[DummyEnemy] = []
## The passages open in the world (Mirrorfold Passage): any Object with `carries(p: Vector2) -> bool` and
## `across(p: Vector2) -> Vector2`. What is dropped or poured onto one arrives on its other side (through()).
var portals: Array = []
## The hosts of rank soldiers standing in the world (Crusade War 4: WarHost.Block, one a ranked squad). A rank is no unit of the field until something reaches for it: every area query below
## first wakes the ranks standing in its area, so they are in its answer like anyone else. Empty (every town night): each query is the scan it always was.
var rank_hosts: Array = []
## True while something only looks (the aim's preview, drawn every frame): nothing wakes, the ranks are not in the answers.
var peeking := false
## The bodies of the field too long to be one point (Crusade War 4: WarBridge while planks lie, its deck). An area query whose area touches such a body anywhere has it in its answer once, as a stand-in
## at the point touched (its `part_in_circle` / `part_in_poly`), so a power that measures again measures there. Empty (every town night): each query is the scan it always was.
var wide: Array = []


## Where `p` ends up after the open passages: the first portal that carries it takes it across; else `p`.
func through(p: Vector2) -> Vector2:
	for portal in portals:
		if is_instance_valid(portal) and portal.carries(p):
			return portal.across(p)
	return p


func spawn(count: int, parent: Node, rng: RandomNumberGenerator) -> void:
	for i in count:
		var e := DummyEnemy.new()
		e.look = look
		e.rng.seed = rng.randi()
		e.ground_pos = Vector2(
			rng.randf_range(bounds.position.x, bounds.end.x),
			rng.randf_range(bounds.position.y, bounds.end.y))
		for attempt in 20:
			if env == null or not env.blocked(e.ground_pos, 0.3):
				break
			e.ground_pos = Vector2(
				rng.randf_range(bounds.position.x, bounds.end.x),
				rng.randf_range(bounds.position.y, bounds.end.y))
		add(e)
		parent.add_child(e)


func add(e: DummyEnemy) -> void:
	e.bounds = bounds
	e.lights = lights
	if env != null:
		e.blocked = env.blocked
		e.block_env = env
	_enemies.append(e)


## Take one unit out of the field: it left the map (a citizen escaped) rather than died.
func remove(e: DummyEnemy) -> void:
	_enemies.erase(e)


func clear() -> void:
	for e in _enemies:
		if not is_instance_valid(e):
			continue
		if e.is_inside_tree():
			e.queue_free()
		else:
			e.free()
	_enemies.clear()


## Drop units that are gone or dead, so a four-minute mission does not keep scanning corpses.
func purge() -> void:
	var keep: Array[DummyEnemy] = []
	for e in _enemies:
		if is_instance_valid(e) and e.is_alive():
			keep.append(e)
	_enemies = keep


func alive() -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	for e in _enemies:
		if is_instance_valid(e) and e.is_alive():
			out.append(e)
	return out


func in_radius(center: Vector2, r: float) -> Array[DummyEnemy]:
	if not rank_hosts.is_empty():
		wake_radius(center, r)
	var out := fighters_in_radius(center, r)
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy: return w.part_in_circle(center, r))
	return out


## Puts the wide bodies `part_of(body) -> DummyEnemy` (null: not touched) finds into `out`: each once, in its own place when the scan had found its middle already.
func _widen(out: Array[DummyEnemy], part_of: Callable) -> void:
	for w in wide:
		if not is_instance_valid(w):
			continue
		var part: DummyEnemy = part_of.call(w)
		if part == null:
			continue
		var i := out.find(w)
		if i >= 0:
			out[i] = part
		else:
			out.append(part)


## The wide bodies within `r` of `center`, and those touched by the convex shape `poly`: for a power that scans the field by a rule of its own (a fissure, a beam, a line). None in a town.
func wide_near(center: Vector2, r: float) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy: return w.part_in_circle(center, r))
	return out


func wide_in(poly: PackedVector2Array) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy: return w.part_in_poly(poly))
	return out


## The shapes those powers ask with: a cone (cone_has(), `half_angle` at most PI / 2), and the strip within `half_width` of the line a -> b.
static func cone_poly(center: Vector2, dir: Vector2, radius: float, half_angle: float) -> PackedVector2Array:
	var out := PackedVector2Array([center])
	var n := maxi(ceili(half_angle / 0.2), 1)
	for k in range(-n, n + 1):
		out.append(center + dir.rotated(half_angle * float(k) / float(n)) * radius)
	return out


static func strip_poly(a: Vector2, b: Vector2, half_width: float) -> PackedVector2Array:
	var side := (b - a).normalized().orthogonal() * half_width
	return PackedVector2Array([a - side, b - side, b + side, a + side])


static func rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


## The living units within `r` of `center`, waking no rank: what the war's own looks and blows ask (the ranks answer those by their own cheap reads).
func fighters_in_radius(center: Vector2, r: float) -> Array[DummyEnemy]:
	var t__ := BPFenemy_field.begin()
	var r__: Array[DummyEnemy] = fighters_in_radius__enemy_field(center, r)
	BPFenemy_field.add(&"f:enemy_field.fighters_in_radius", t__)
	BPFenemy_field.count(&"nf:enemy_field.fighters_in_radius")
	return r__


func fighters_in_radius__enemy_field(center: Vector2, r: float) -> Array[DummyEnemy]:
	# One pass, the cheap distance first (Crusade War 4 A5: every squad's look asks this of the whole field): the same units in the same order as alive() filtered by distance.
	var out: Array[DummyEnemy] = []
	var r2 := r * r
	for e in _enemies:
		if is_instance_valid(e) and e.ground_pos.distance_squared_to(center) <= r2 and e.is_alive():
			out.append(e)
	return out


## Wakes every rank within `r` of `at` into a unit of the field; how many woke. Nothing without rank hosts, nor while peeking.
func wake_radius(at: Vector2, r: float) -> int:
	if rank_hosts.is_empty() or peeking:
		return 0
	var n := 0
	var box := Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)
	for host in rank_hosts:
		if _reaches(host.bounds(), box):
			n += host.wake_in_radius(at, r)
	return n


## A hole in the ground looks many times a second for whoever stands over it: the ranks within `r` of `at` for whom `falls(point) -> bool` holds wake, to fall as anyone does, and no others. No power reaches
## for the ground here (WarHost.touch), so the men awake near the hole may fall back into their ranks.
func wake_falling(at: Vector2, r: float, falls: Callable) -> void:
	if peeking:
		return
	for host in rank_hosts:
		for i: int in host.near(at, r):
			if bool(falls.call(host.point(i))):
				host.wake_one(i)


## Wakes every rank standing in `r` (edges included); how many woke.
func wake_rect(r: Rect2) -> int:
	if rank_hosts.is_empty() or peeking:
		return 0
	var n := 0
	for host in rank_hosts:
		if _reaches(host.bounds(), r):
			n += host.wake_in_rect(r)
	return n


## Wakes every rank in `box` that `hit(point) -> bool` takes: a query whose shape is neither a circle nor a box.
func wake_where(box: Rect2, hit: Callable) -> int:
	if rank_hosts.is_empty() or peeking:
		return 0
	var n := 0
	for host in rank_hosts:
		if _reaches(host.bounds(), box):
			n += host.wake_where(box, hit)
	return n


## Wakes every rank in_lane() would take.
func wake_lane(origin: Vector2, dir: Vector2, half_width: float, along_min: float, along_max: float) -> int:
	if rank_hosts.is_empty() or peeking or along_max < along_min:
		return 0
	var side := dir.orthogonal()
	var box := Rect2(origin + dir * along_min, Vector2.ZERO).expand(origin + dir * along_max).grow(half_width)
	return wake_where(box, func(g: Vector2) -> bool:
		var rel := g - origin
		var along := rel.dot(dir)
		return along >= along_min and along <= along_max and absf(rel.dot(side)) <= half_width)


## Whether two boxes meet, edges included, a box of no width (one file of ranks) among them (Rect2.intersects() passes that over).
static func _reaches(a: Rect2, b: Rect2) -> bool:
	return a.position.x <= b.end.x and b.position.x <= a.end.x and a.position.y <= b.end.y and b.position.y <= a.end.y


## The nearest rank of any host nearer `at` than `within` wakes, no other; the unit it is now, or null.
func wake_nearer(at: Vector2, within: float) -> DummyEnemy:
	if rank_hosts.is_empty() or peeking:
		return null
	var best: Variant = null
	var best_i := -1
	var best_d := within
	for host in rank_hosts:
		var i: int = host.nearest(at, best_d)
		if i >= 0:
			best = host
			best_i = i
			best_d = host.point(i).distance_to(at)
	return best.wake_one(best_i) if best != null else null


## The `n` living nearest `at` are all units of the field afterwards: the ranks among them wake, no others. What a power that takes the nearest few asks before it looks; `within` is how far it looks
## (nobody beyond it wakes, and only the blocks and units in it are weighed: a whole field of a thousand ranks costs 3 ms a question).
func wake_nearest(at: Vector2, n: int, within := INF) -> int:
	if peeking or n <= 0 or rank_hosts.is_empty():
		return 0
	var ranks := []  # [host, rank, point]
	if within < INF:
		for host in rank_hosts:
			for i: int in host.near(at, within):
				ranks.append([host, i, host.point(i)])
	else:
		ranks = rank_points()
	if ranks.is_empty():
		return 0
	var first := []  # [distance squared, host, rank], the nearest first and never more than `n`; host null for a unit
	for row: Array in ranks:
		_among_first(first, n, (row[2] as Vector2).distance_squared_to(at), row[0], row[1])
	for e in fighters_in_radius(at, within) if within < INF else alive():
		if not (e is Person and (e as Person).inside):
			_among_first(first, n, e.ground_pos.distance_squared_to(at), null, -1)
	var woke := 0
	for row: Array in first:
		if row[1] != null and row[1].wake_one(row[2]) != null:
			woke += 1
	return woke


## One more for the list of the `n` nearest: he goes in behind whoever is as near as he.
static func _among_first(first: Array, n: int, d: float, host, i: int) -> void:
	if first.size() >= n and d >= float(first[-1][0]):
		return
	var k := first.size()
	while k > 0 and d < float(first[k - 1][0]):
		k -= 1
	first.insert(k, [d, host, i])
	if first.size() > n:
		first.pop_back()


## Every rank standing, [[host, rank index, point]]: what a power that weighs the whole field reads (host.wake_one(index) makes that one a unit). Wakes nobody.
func rank_points() -> Array:
	var out: Array = []
	if peeking:
		return out
	for host in rank_hosts:
		for row: Array in host.points():
			out.append([host, int(row[0]), row[1]])
	return out


## How many of `side` (0: anyone) live within `r` of `at`, units and ranks together; nobody wakes.
func count_in_radius(at: Vector2, r: float, side: int) -> int:
	var n := 0
	for e in fighters_in_radius(at, r):
		if side == 0 or (e is Person and (e as Person).side == side):
			n += 1
	for host in rank_hosts:
		n += host.count_in_radius(at, r, side)
	return n


## A command laid on the whole field (Voice of God) reaches every rank host as one body when its wave comes to the host's middle, `wave_speed` a second from `origin` (0: at once); nobody wakes.
## Voice of God's words: kneel, halt, flee, gather, return hold a host for `seconds`; any other leaves the ranks be.
func compel_ranks(cmd: StringName, seconds: float, origin: Vector2, wave_speed: float) -> void:
	for host in rank_hosts:
		host.compel(cmd, seconds, origin, wave_speed)


## The living standing in `r` (edges included), without building the list of everyone alive first: cheap enough to
## ask every frame about a small patch of a big town (The Folded Ward).
func in_rect(r: Rect2) -> Array[DummyEnemy]:
	if not rank_hosts.is_empty():
		wake_rect(r)
	var out := fighters_in_rect(r)
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy: return w.part_in_poly(rect_poly(r)))
	return out


## in_rect(), waking no rank.
func fighters_in_rect(r: Rect2) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	var lo := r.position
	var hi := r.end
	for e in _enemies:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var g := e.ground_pos
		if g.x >= lo.x and g.x <= hi.x and g.y >= lo.y and g.y <= hi.y:
			out.append(e)
	return out


## The living standing in any of `rects` (edges included), in one pass over the field and in its own order: the few patches around a mission's posts.
func in_rects(rects: Array[Rect2]) -> Array[DummyEnemy]:
	if not rank_hosts.is_empty():
		for r in rects:
			wake_rect(r)
	var out: Array[DummyEnemy] = []
	for e in _enemies:
		if not is_instance_valid(e) or not e.is_alive():
			continue
		var g := e.ground_pos
		for r in rects:
			if g.x >= r.position.x and g.x <= r.end.x and g.y >= r.position.y and g.y <= r.end.y:
				out.append(e)
				break
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy:
			for r in rects:
				var part: DummyEnemy = w.part_in_poly(rect_poly(r))
				if part != null:
					return part
			return null)
	return out


func in_lane(origin: Vector2, dir: Vector2, half_width: float, along_min: float, along_max: float) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	var side := dir.orthogonal()
	if not rank_hosts.is_empty():
		wake_lane(origin, dir, half_width, along_min, along_max)
	for e in alive():
		var rel := e.ground_pos - origin
		var along := rel.dot(dir)
		if along >= along_min and along <= along_max and absf(rel.dot(side)) <= half_width:
			out.append(e)
	if not wide.is_empty() and along_max > along_min:
		_widen(out, func(w) -> DummyEnemy: return w.part_in_poly(strip_poly(origin + dir * along_min, origin + dir * along_max, half_width)))
	return out


## source: ground position the damage came from, so the death reaction can move away from it.
func kill(e: DummyEnemy, kind: StringName, source := Vector2.INF) -> bool:
	if not is_instance_valid(e) or not e.is_alive():
		return false
	if e.has_meta(&"decoy"):
		# A decoy (Mirrorfold's glass twin) is no one: struck down it shatters, and no count, credit or director hears of it.
		e.die(kind, source)
		return false
	e.die(kind, source)
	if e.is_alive():
		return false  # spared (Person.deathless): it fell, it did not die
	enemy_killed.emit(e, kind)
	return true


## Freeze living enemies within radius that are not frozen yet; returns how many were frozen.
## Already frozen enemies keep their timer. `on_thaw(enemy)` fires when each one's ice runs out.
func freeze_radius(center: Vector2, r: float, seconds: float, on_thaw := Callable()) -> int:
	var count := 0
	for e in in_radius(center, r):
		if e.is_frozen():
			continue
		count += 1
		e.freeze(seconds, on_thaw)
	return count


func frozen_in_radius(center: Vector2, r: float) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	for e in in_radius(center, r):
		if e.is_frozen():
			out.append(e)
	return out


func knock_from(center: Vector2, r_min: float, r_max: float, force: float) -> void:
	if not rank_hosts.is_empty():
		wake_radius(center, r_max)
	for e in alive():
		var rel := e.ground_pos - center
		var d := rel.length()
		if d < r_min or d > r_max:
			continue
		var dir := rel / d if d > 0.001 else Vector2.RIGHT.rotated(e.rng.randf() * TAU)
		e.knock(dir * force * (1.0 - 0.5 * d / r_max))


func pull(center: Vector2, radius: float, strength: float, swirl: float, delta: float) -> void:
	if not rank_hosts.is_empty():
		wake_radius(center, radius)
	for e in alive():
		if e.state == DummyEnemy.State.PULLED or e.ground_pos.distance_squared_to(center) <= radius * radius:
			e.pull_step(center, strength, swirl, delta)


## Like pull(), but only for enemies within `radius` of `center`: one already PULLED by another funnel, wherever it is, is not touched
## (two funnels at once must not drag each other's captives).
func pull_near(center: Vector2, radius: float, strength: float, swirl: float, delta: float) -> void:
	if not rank_hosts.is_empty():
		wake_radius(center, radius)
	for e in alive():
		if e.ground_pos.distance_squared_to(center) <= radius * radius:
			e.pull_step(center, strength, swirl, delta)


## Whether ground point `g` lies in the cone at `center` facing `dir` (a unit vector): within `radius` of it and within
## `half_angle` (radians) either side of `dir`. At PI / 2 the cone is the half disc in front of `center` (Heaven's Door),
## the line through `center` across `dir` included; `center` itself is in it.
static func cone_has(g: Vector2, center: Vector2, dir: Vector2, radius: float, half_angle: float) -> bool:
	var rel := g - center
	var d := rel.length()
	if d > radius:
		return false
	if d < 0.000001:
		return true
	return rel.dot(dir) / d >= cos(half_angle) - 0.000001


## How fast a pull toward a centre moves something `d` from it: `near` a second at the centre, falling evenly to `far`
## at `radius` (and `far` beyond it).
static func cone_speed(d: float, radius: float, near: float, far: float) -> float:
	return lerpf(near, far, clampf(d / radius, 0.0, 1.0))


## Where something at `g` ends a step of `step` ground units straight toward `to` (never past it): the whole step when it
## ends on open ground (on the map, not in a wall or a building -- env.blocked()); else the step along each ground axis
## alone (sliding along the wall), the longer first; else nowhere new (`g`: held against the wall).
func carry_toward(g: Vector2, to: Vector2, step: float) -> Vector2:
	var rel := to - g
	var d := rel.length()
	if d < 0.000001 or step <= 0.0:
		return g
	var move := rel * (minf(step, d) / d)
	var tries: Array[Vector2] = [g + move]
	if absf(move.x) >= absf(move.y):
		tries.append_array([g + Vector2(move.x, 0.0), g + Vector2(0.0, move.y)])
	else:
		tries.append_array([g + Vector2(0.0, move.y), g + Vector2(move.x, 0.0)])
	for q in tries:
		if q != g and bounds.has_point(q) and (env == null or not env.blocked(q)):
			return q
	return g


## The living in the cone at `center` facing `dir` (cone_has()).
func in_cone(center: Vector2, dir: Vector2, radius: float, half_angle: float) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	if not rank_hosts.is_empty():
		wake_where(Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0),
			func(g: Vector2) -> bool: return g.distance_squared_to(center) <= radius * radius and cone_has(g, center, dir, radius, half_angle))
	for e in fighters_in_radius(center, radius):
		if cone_has(e.ground_pos, center, dir, radius, half_angle):
			out.append(e)
	if not wide.is_empty():
		_widen(out, func(w) -> DummyEnemy: return w.part_in_poly(cone_poly(center, dir, radius, minf(half_angle, PI * 0.5))))
	return out


## A pull toward `center` over its cone (in_cone()), `delta` seconds of it: everyone there is moved straight toward it at
## cone_speed() -- `near` a second at the centre falling evenly to `far` at `radius` -- by carry_toward() (sliding
## along walls, never through them). It is a carry, not a hold: they keep their minds and their own walking. Those for
## whom `skip(e) -> bool` is true are left. Returns everyone it reached (moved or held against a wall).
func pull_cone(center: Vector2, dir: Vector2, radius: float, half_angle: float, near: float, far: float, delta: float,
		skip := Callable()) -> Array[DummyEnemy]:
	var out: Array[DummyEnemy] = []
	for e in in_cone(center, dir, radius, half_angle):
		if skip.is_valid() and skip.call(e):
			continue
		var d := e.ground_pos.distance_to(center)
		e.ground_pos = carry_toward(e.ground_pos, center, cone_speed(d, radius, near, far) * delta)
		e._sync_position()
		out.append(e)
	return out


func release_all() -> void:
	for e in alive():
		e.release()
