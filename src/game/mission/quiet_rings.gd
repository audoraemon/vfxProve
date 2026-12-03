class_name QuietRings
extends RefCounted
## Quiet rings (Tier 1 groundwork G1; extracted from StarfallDirector, behaviour unchanged): a ring of QUIET_R round each held spot. The soldiers and the idle
## citizens inside a ring are moved out and held (`post_held`), anyone else who walks in is turned away, and when a spot stops being held its men are given
## back. A director owns one, sets it up with its spots and two callables, and calls `step()` every frame. All of it is deterministic: no RNG.
##
## - `held_by` -- Callable() -> Array[int]: the spots held now, by index.
## - `is_mine` -- Callable(p: Person) -> bool: never moved or turned away (the watchmen, the carriers, the candidates).
## - `watcher_at` -- Callable(i: int) -> Vector2 (optional): where the one waiting at spot `i` stands, so a man moved in play is no witness to him.
## - `gate_checkers` (off by default; StarfallDirector turns it on) -- the gate's checkers (GateCheck) at a held spot are held where they stand (the Warning's posts lie just inside the gates).

## No one else may stand within QUIET_R of a held spot (first guess). The men moved out of a ring are put QUIET_R + QUIET_MARGIN from every spot.
const QUIET_R := 3.0
const QUIET_MARGIN := 0.5
## Seconds between one turning-away of the same person.
const HUSH_EVERY := 0.5
## An idle citizen drifts about his anchor: one anchored within this of a spot is re-anchored at setup, past ANCHOR_R + QUIET_MARGIN.
const ANCHOR_R := 4.5
## The minds the hush leaves alone: a fright, a fight, the god's hold, a sleeper.
const HUSH_SKIP := [Person.Mind.PANIC, Person.Mind.FLEE, Person.Mind.SHELTER, Person.Mind.FIGHT, Person.Mind.ASLEEP, Person.Mind.WHISPERED,
	Person.Mind.CONFUSED, Person.Mind.COMPELLED, Person.Mind.RALLY]
## How a man's nearness to a spot is read: where he stands, where he stands or is posted, or where he is anchored.
enum Gap { HERE, HERE_OR_POSTED, ANCHORED }

var held_by: Callable
var is_mine: Callable
var watcher_at: Callable
var gate_checkers := false
## The ring's radius (setup's `ring`).
var r := QUIET_R

var _d: MissionDirector
## The spots' ground (each spot's walkable point).
var _spots: Array[Vector2] = []
## The soldiers held for the spots, each Person -> {"post": the spot's index, "moved": whether he was moved out, "was": his own `post`, "far": his watch_far}.
var _men := {}
## The idle citizens re-anchored out of a ring, each Person -> {"post": index, "was": his anchor}.
var _folk := {}
## Which spots have been held, and which let go.
var _held_once: Array[bool] = []
var _freed: Array[bool] = []
## Each person turned away -> the hush clock he was turned at.
var _turned := {}
var _hush_clock := 0.0


## The wish filter for raw `spots` (readable before setup): each Vector3(x, y, ring plus margin).
static func keepout_of(spots: Array, ring := QUIET_R) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for at: Vector2 in spots:
		out.append(Vector3(at.x, at.y, ring + QUIET_MARGIN))
	return out


## Once, on the director's first step (the town is its own by then): the walkable ground of each spot, then the men and the idle citizens inside a ring held
## now are moved out and held, each checker of a held spot's gate too. Nearest first, then instance order.
func setup(d: MissionDirector, spots: Array[Vector2], ring := QUIET_R) -> void:
	_d = d
	r = ring
	_spots.clear()
	for at in spots:
		_spots.append(d._walkable(at))
	_held_once.resize(_spots.size())
	_freed.resize(_spots.size())
	_held_once.fill(false)
	_freed.fill(false)
	var held := _held()
	for i in held:
		_held_once[i] = true
	var used: Array[Vector2] = []
	var crowd := d.crowd
	# The gate checkers first (GateCheck.checkers() skips a man held here), each held where he stands unless he is in a ring.
	if gate_checkers and crowd.gate_check != null and d.town != null:
		for i in held:
			var gate := _gate_of(_spots[i])
			if gate == null:
				continue
			for c in crowd.gate_check.checkers(gate):
				_hold(c, i, false, c.post)
	var movers: Array = []
	for v: Variant in crowd.soldiers:
		if not MissionDirector._alive(v) or (v as Person).inside:
			continue
		var p := v as Person
		var i := _ring_of(p, held, r, Gap.HERE_OR_POSTED)
		if i >= 0:
			movers.append([p, i, _gap(p, i, Gap.HERE_OR_POSTED)])
	for m: Array in _nearest_first(movers):
		_move_soldier(m[0] as Person, int(m[1]), used)
	var folk: Array = []
	for v: Variant in crowd.citizens:
		if not MissionDirector._alive(v):
			continue
		var p := v as Person
		if p.inside or p.mind != Person.Mind.CALM or p.has_goal() or d.reserved.has(p) or _mine(p):
			continue
		var i := _ring_of(p, held, ANCHOR_R, Gap.ANCHORED)
		if i >= 0:
			folk.append([p, i, _gap(p, i, Gap.ANCHORED)])
	for m: Array in _nearest_first(folk):
		var p := m[0] as Person
		var at := _out_spot(p.anchor, int(m[1]), used, ANCHOR_R + QUIET_MARGIN)
		if at == Vector2.INF:
			continue
		used.append(at)
		_folk[p] = {"post": int(m[1]), "was": p.anchor}
		if p.ground_pos.distance_to(_spots[int(m[1])]) <= ANCHOR_R:  # (before the first frame: nobody sees him set down)
			p.ground_pos = at
			p._path = PackedVector2Array()
			p._target = at
		p.anchor = at


## Every frame: a spot that stopped being held gives its men back, then anyone near a held spot is turned away.
func step(delta: float) -> void:
	if _d == null:
		return
	_release_posts()
	_hush_step(delta)


## Moves spot `i` to `at` (walkable ground near it): a moving doorstep ring (the Tribute's). First every man and citizen held for spot `i` is given back by the
## normal release path (his post and anchor restored, `post_held` off), then the spot moves; whoever now stands in the new ring is cleared by the next step()'s hush.
func move_spot(i: int, at: Vector2) -> void:
	if _d == null or i < 0 or i >= _spots.size():
		return
	_release_spot(i)
	_spots[i] = _d._walkable(at)


## `p` is one of the men held for a spot: no town duty takes him (the director's `busy()`).
func busy(p: Person) -> bool:
	return _men.has(p)


## The wish filter (spec 4, I9): each spot's ring with its margin, from the spots as set.
func keepout() -> Array[Vector3]:
	return keepout_of(_spots, r)


## Spot `i`'s ground.
func spot(i: int) -> Vector2:
	return _spots[i]


## Gives every held man and citizen back (as a released spot does) and stops.
func teardown() -> void:
	for p: Variant in _men.keys():
		var rec := _men[p] as Dictionary
		_give_back(p, rec)
		_let_go(p, rec)
	_men.clear()
	for p: Variant in _folk.keys():
		if MissionDirector._alive(p):
			(p as Person).anchor = (_folk[p] as Dictionary).was
	_folk.clear()
	_turned.clear()
	# Break the cycle (director <-> rings through the callables): after this, step() does nothing.
	_d = null
	held_by = Callable()
	is_mine = Callable()
	watcher_at = Callable()
	_spots.clear()
	_held_once.clear()
	_freed.clear()


func _held() -> Array[int]:
	var out: Array[int] = []
	if held_by.is_valid():
		for i: int in held_by.call():
			out.append(i)
	return out


func _mine(p: Person) -> bool:
	return is_mine.is_valid() and bool(is_mine.call(p))


## [person, post, gap] rows, the nearest first, then in instance order (the same order on every run: no RNG).
func _nearest_first(rows: Array) -> Array:
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if not is_equal_approx(float(a[2]), float(b[2])):
			return float(a[2]) < float(b[2])
		return (a[0] as Person).get_instance_id() < (b[0] as Person).get_instance_id())
	return rows


## The gate nearest to `at`, or null.
func _gate_of(at: Vector2) -> Structure:
	var best: Structure = null
	for g in _d.town.gates:
		if is_instance_valid(g) and (best == null or g.center().distance_to(at) < best.center().distance_to(at)):
			best = g
	return best


## The index of the held spot whose ring (`rad`) holds `p`, the nearest first; -1 for none.
func _ring_of(p: Person, held: Array[int], rad: float, how: Gap) -> int:
	var best := -1
	var best_d := INF
	for i in held:
		var d := _gap(p, i, how)
		if d <= rad and d < best_d:
			best = i
			best_d = d
	return best


## How near `p` is to spot `i`, read as `how`.
func _gap(p: Person, i: int, how: Gap) -> float:
	match how:
		Gap.HERE:
			return p.ground_pos.distance_to(_spots[i])
		Gap.ANCHORED:
			return p.anchor.distance_to(_spots[i])
	return minf(p.ground_pos.distance_to(_spots[i]), p.anchor.distance_to(_spots[i]))


## A soldier out of a ring (B2): his `post` saved and set to the new spot, sent there and placed, `watch_far` off; held until the spot is let go.
func _move_soldier(p: Person, i: int, used: Array[Vector2], place := true) -> void:
	var from := p.anchor if p.anchor.distance_to(_spots[i]) < p.ground_pos.distance_to(_spots[i]) else p.ground_pos
	var at := _out_spot(from, i, used, r + QUIET_MARGIN, true, Vector2.INF if place else p.ground_pos)  # in play he walks out: a way that never leads in
	if at == Vector2.INF:
		at = _clear_spot(p.ground_pos, used, place)  # no straight way out: the nearest ground that is clear, set there (setup) or walked to (in play)
	if at == Vector2.INF and not place:
		at = p.ground_pos  # nothing at all in reach: he stands where he is, held
	if at == Vector2.INF:
		_hold(p, i, false, p.post)
		return
	used.append(at)
	if _men.has(p):
		# Already held (a gate checker held where he stood): now moved too, so his own `post` is given back with the rest.
		(_men[p] as Dictionary).moved = true
	else:
		_hold(p, i, true, p.post)
	p.post = at
	p.send_to_post(at)
	if place:  # only before the first frame; in play he is walked there
		p.ground_pos = at
		p._path = PackedVector2Array()
		p._target = at


## The nearest walkable ground to `from` (inside the walls, not taken, in a clear line from `from`) that is quiet: at setup at least QUIET_R + QUIET_MARGIN from
## every spot; in play more than Crowd.DOOM_WITNESS (plus a hand's breadth) from every waiting watcher, so whoever stands there is no witness. Vector2.INF for none.
func _clear_spot(from: Vector2, used: Array[Vector2], at_setup: bool) -> Vector2:
	var grid := _d.crowd._grid
	var watchers: Array[Vector2] = []
	for k in _held():
		watchers.append(watcher_at.call(k) if watcher_at.is_valid() else _spots[k])
	for step in range(1, 17):
		var d := 0.5 * float(step)
		for a in 16:
			var v := from + Vector2.RIGHT.rotated(TAU * float(a) / 16.0) * d
			if grid != null and (not grid.walkable(v) or not grid.clear_line(from, v)):
				continue
			if Walls.outside(v):
				continue
			var fits := true
			if at_setup:
				for sp in _spots:
					fits = fits and sp.distance_to(v) >= r + QUIET_MARGIN - 0.01
			else:
				for w in watchers:
					fits = fits and w.distance_to(v) > Crowd.DOOM_WITNESS + 0.25
			for u in used:
				fits = fits and u.distance_to(v) >= 0.8
			if fits:
				return v
	return Vector2.INF


## Holds `p` for spot `i` (busy): `moved` says his `post` was changed and must be given back, `was` what it was.
func _hold(p: Person, i: int, moved: bool, was: Vector2) -> void:
	if _men.has(p):
		return
	_men[p] = {"post": i, "moved": moved, "was": was, "far": p.watch_far}
	p.watch_far = false
	p.post_held = true


## The nearest ground to spot `i` along the line out from it through `from`, at least `rad` from every spot and not already taken, inside the walls and
## walkable (unless `within_walls` is off, for a walker turned back through the gate): tries each distance (nearest first) at the line's angle, then turning away from it. Vector2.INF for none. No RNG.
func _out_spot(from: Vector2, i: int, used: Array[Vector2], rad: float, within_walls := true, walk_from := Vector2.INF) -> Vector2:
	var away := from - _spots[i]
	var dir := away.normalized() if away.length() > 0.05 else (-_spots[i]).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.UP
	var grid := _d.crowd._grid
	for step in 10:
		var d := rad + 0.5 * float(step)
		for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.5, -2.5, PI]:
			var v := _spots[i] + dir.rotated(a) * d
			if grid != null and not grid.walkable(v):
				continue
			if within_walls and Walls.outside(v):
				continue
			if walk_from != Vector2.INF and grid != null and not grid.clear_line(walk_from, v):
				continue  # a walker is sent where he can walk, in a straight line
			if walk_from != Vector2.INF and not _walks_out(walk_from, v, i):
				continue  # and his walk never goes in towards the spot (nor into another's ring)
			var fits := true
			for sp in _spots:
				fits = fits and sp.distance_to(v) >= rad - 0.01
			for u in used:
				fits = fits and u.distance_to(v) >= 0.8
			if fits:
				return v
	return Vector2.INF


## Whether the straight walk `a` -> `b` only ever goes away from spot `i` (no nearer than where it starts) and keeps clear of the other spots' rings.
func _walks_out(a: Vector2, b: Vector2, i: int) -> bool:
	var d0 := a.distance_to(_spots[i])
	for k in range(1, 9):
		var q := a.lerp(b, float(k) / 8.0)
		if q.distance_to(_spots[i]) < d0 - 0.05:
			return false
		for j in _spots.size():
			if j != i and q.distance_to(_spots[j]) < r and q.distance_to(_spots[j]) < a.distance_to(_spots[j]):
				return false
	return true


## While a spot is held, anyone else within its ring is turned away -- not a carrier, a reserved man, one the god holds or one in flight: a goal
## inside the ring is moved out past it, one idle inside is walked out. A far-seeing man (`watch_far`) is turned from WATCH_SIGHT. A soldier at a post of
## the town (POST or HOLD, not on a job) who stands inside is taken as setup took the rest. Each is turned at most every HUSH_EVERY seconds.
func _hush_step(delta: float) -> void:
	_hush_clock += delta
	var held := _held()
	if held.is_empty():
		return
	var crowd := _d.crowd
	# Only the people near a held spot can be turned: ask the field for each ring's patch (its widest turn radius is the far-seer's), never every soldier and citizen.
	var reach := maxf(r + QUIET_MARGIN, Crowd.WATCH_SIGHT + 0.5)
	var patches: Array[Rect2] = []
	for i in held:
		patches.append(Rect2(_spots[i] - Vector2(reach, reach), Vector2(reach, reach) * 2.0))
	var near := {}
	for e in crowd._field.in_rects(patches):
		if e is Person and (crowd.soldiers.has(e) or crowd.citizens.has(e)):  # (the people of the crowd, not the rescue's or a shelter's)
			near[e] = true
	# A held man who is not near still loses his far sight (as it was when everyone was scanned).
	for v: Variant in _men.keys():
		if MissionDirector._alive(v):
			(v as Person).watch_far = false
	var rows: Array = []
	for v: Variant in near.keys():
		rows.append(v)
	rows.sort_custom(func(x: Person, y: Person) -> bool:
		if x.soldier != y.soldier:
			return x.soldier
		return x.get_instance_id() < y.get_instance_id())
	for v: Variant in rows:
		if not MissionDirector._alive(v):
			continue
		var p := v as Person
		# A wisher or wish target who is out walking his day is turned away too (I9): the wish is his, not the ring.
		if p.inside or p.mind in HUSH_SKIP or (_d.reserved.has(p) and (p.soldier or p.mind != Person.Mind.CALM)) or _mine(p):
			continue
		if _men.has(p):
			continue
		var rad := maxf(r + QUIET_MARGIN, Crowd.WATCH_SIGHT + 0.5) if p.watch_far else r + QUIET_MARGIN  # turned on the ring's margin, so he is out before he can see
		var i := _ring_of(p, held, rad, Gap.HERE)
		if i < 0 or _hush_clock - float(_turned.get(p, -INF)) < HUSH_EVERY:
			continue
		_turned[p] = _hush_clock
		var used: Array[Vector2] = []
		if p.soldier and (p.mind == Person.Mind.POST or p.mind == Person.Mind.HOLD) and p.corps == Person.Corps.NONE:
			_move_soldier(p, i, used, false)
			continue
		var at := _out_spot(p.ground_pos, i, used, rad + QUIET_MARGIN, false, p.ground_pos)  # a walker is turned back the way he came, even out through the gate
		if at != Vector2.INF:
			p.set_goal(at)


## A spot that stops being held gives its men back: each moved soldier's `post` is restored and he goes back to it (B2: Crowd.off_duty() would do nothing
## for a man on a post), each re-anchored citizen's anchor too.
func _release_posts() -> void:
	for i in _freed.size():
		if _freed[i] or not _held_once[i] or _held().has(i):
			continue
		_freed[i] = true
		_release_spot(i)


## Gives back every man and citizen held for spot `i`: each moved soldier's `post` restored (unless his own post lies in a ring still held, then he is let go with that one).
func _release_spot(i: int) -> void:
	var held := _held()
	for p: Variant in _men.keys():
		if int((_men[p] as Dictionary).post) == i:
			var rec := _men[p] as Dictionary
			var home := _home_ring(p, held)
			if home >= 0 and home != i:
				rec.post = home  # his own post lies in a ring still held: he is let go with that one, never walked into it
				continue
			_give_back(p, rec)
			_let_go(p, rec)
			_men.erase(p)
	for p: Variant in _folk.keys():
		if int((_folk[p] as Dictionary).post) == i:
			if MissionDirector._alive(p):
				(p as Person).anchor = (_folk[p] as Dictionary).was
			_folk.erase(p)


## The held spot whose ring (with its margin) holds the town post of soldier `p`, or the straight way home to it, else -1.
func _home_ring(p: Variant, held: Array[int]) -> int:
	if not MissionDirector._alive(p) or (p as Person).town_post == Vector2.INF:
		return -1
	var from := (p as Person).ground_pos
	var home := (p as Person).town_post
	for j in held:
		for k in range(0, 13):  # his own post, or any step of the straight way home, in the ring
			if from.lerp(home, float(k) / 12.0).distance_to(_spots[j]) < r + QUIET_MARGIN + 0.5:
				return j
	return -1


## A released man is no longer held: his sight back (as a checker had it) and the wall loop may walk him on.
func _let_go(p: Variant, rec: Dictionary) -> void:
	if MissionDirector._alive(p):
		(p as Person).watch_far = bool(rec.get("far", false))
		(p as Person).post_held = false


## One soldier given back: his own `post` again (so `post == town_post`: GateCheck and GuardJobs take him as before), and back to it.
func _give_back(p: Variant, rec: Dictionary) -> void:
	if not MissionDirector._alive(p) or not bool(rec.moved):
		return
	var s := p as Person
	s.post = rec.was
	if s.mind == Person.Mind.POST or s.mind == Person.Mind.HOLD:
		s.back_to_post()
