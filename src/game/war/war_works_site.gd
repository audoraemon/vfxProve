class_name WarWorksSite
extends RefCounted
const BPFwar_works_site := preload("res://src/core/bench_prof.gd")
const BPX172 := preload("res://src/core/bench_prof.gd")
## Crusade War 4 (D3, spec 8): our troops build the captains' works in view, in the first BUILD_WINDOW seconds of the battle, and the wall's fire arrows light the oil.
##   Builders: clampi(h / 20, 2, 8) figures of our line leave their posts at 0 s (the director moves them into a squad of their own, `builders`), fetch a prop (stakes, timber, a pot) from a store
##   behind our line (anchors.line - facing x STORE_BACK), carry it to their work and work there. A work's progress is builder-seconds / BUILD_SECONDS; WarWorks.lay() gives it the strength of
##   that progress. A builder whose work is done helps the work with the most left. When every work is done, or frozen, the builders go back to the squads they came from and their posts.
##   Freezing: a work stops growing at BUILD_WINDOW, or at the first of Halcyon's figures within ARRIVE_STOP of its spot (the director's halcyon_near; I1 makes it count ranks), and stays as built:
##   half-built stakes strike fewer figures, a half-built barricade takes fewer blows, a pot is there only whole.
##   Fire arrows: each look, every placed, unlit pot with OIL_CROWD or more of Halcyon within WarWorks.OIL_R is shot at by the nearest living wall archer, one arrow a pot, flying FIRE_FLIGHT
##   seconds at any distance (ruling CW4-P8); on landing the oil is lit with a fresh cast serial of the director's (never -1: a burn is one blow however long it lasts). No archer left: it waits.
##   The tag WORKS 0:20 shows over the site until the building is over. Everything here is a function of the clock and the figures: no random numbers.

const BUILD_WINDOW := 20.0
const BUILD_SECONDS := {"stakes": 12.0, "oil": 6.0, "barricade": 16.0}
const ARRIVE_STOP := 4.0
const OIL_CROWD := 3
const FIRE_FLIGHT := 1.6
## No fire arrow is loosed while one of ours stands within the pot's burn radius and this much more (BL-7).
const FIRE_CLEAR := 0.5
## One builder for every BUILDERS_PER of Halcyon, at least BUILDERS_MIN and at most BUILDERS_MAX.
const BUILDERS_PER := 20
const BUILDERS_MIN := 2
const BUILDERS_MAX := 8
## How much faster than a walk a builder goes with his load (a design number: the director sets his pace for the job and puts it back).
const BUILD_PACE := 1.5
## The slowest a builder is allowed to cover his own route (route units a second; _pull) and how far short of it he may fall (PULL_SLACK) or get ahead (PULL_CREDIT) before it acts. Person's own
## walk loses time at every waypoint of its route when a step is long (DummyEnemy: Aldermere's walkers rock about a target a step past it). Measured along the route (the length of route left, step
## by step): a loaded builder makes 2.27 route units a second at a 0.016 s step and 1.65 at 0.1 s. The floor sits just under the 60 fps speed, so it does not normally act there, and at a long step
## it brings the walk up to the floor, which is what makes the works stand alike at every step. A pull is at most WALK_FLOOR x the step (what the figure would walk in that step), only toward his
## next waypoint, on his own route.
const WALK_FLOOR := 2.2
const PULL_SLACK := 0.1
const PULL_CREDIT := 0.1
## The most a builder may fall behind the floor (route units): one held up in a crowd does not run to make up what he lost when he is free (I1; the pull is at most a step's worth a frame).
const LAG_MOST := 0.5
## The store stands this far behind our line.
const STORE_BACK := 6.0
## A builder on his way home is taken back by his squad when Halcyon is within this of him.
const HOME_ALARM := 6.0
## How near a stand a builder must be to be there, and the longest a walk may take before the builder gives the work up.
const AT_STAND := 0.8
const WALK_LIMIT := 22.0
const LOOK := 0.25
## A builder's blow sounds every KNOCK_EVERY seconds somewhere on the site (never a bed).
const KNOCK_EVERY := 0.9
const PROPS := {"stakes": "stakes", "barricade": "timber", "oil": "pot"}

var d  # CrusadeDirector
var _works: Array[Dictionary] = []  # {kind, idx, secs, p, frozen, done, spot, stands}
var _builders: Array[Dictionary] = []  # {p, from, post, state, work, j, since, prop}
var _t := 0.0
var _look_t := 0.0
var _shut_t := 0.0  # (the walkers' routes are looked over for ground that has closed every LOOK seconds, the first at once)
var _knock_t := 0.0
var _over := false  # the building is over (every work done or frozen)
var _store := Vector2.ZERO
var _side := Vector2.LEFT  # from the works toward our line
var _centre := Vector2.ZERO
var _shot := {}  # pot spot -> true: its one fire arrow has been loosed
var _flying: Array[Dictionary] = []  # fire arrows in the air: {at, left}
var arrows_loosed := 0
var pulled := 0.0  # ... and the route length they gave
var pulls := 0  # the times a builder was moved by the floor (a test reads it: at 60 fps it should be rare)
var _view: Node2D
var _planned := 0  # builders asked for


## The site of `plan` ({"works" (the kinds in build order), "complete" (true: every work is whole now, no builders), "builders" (the count, default from Halcyon's size)}) on director `dir`.
## `dir.works` must already hold the plan's works (laid at progress 0 for a build in view).
func setup(dir, plan: Dictionary) -> WarWorksSite:
	d = dir
	var oil_n := 0
	for k: Variant in plan.get("works", []):
		var kind := String(k)
		var idx := 0
		if kind == "oil":
			idx = oil_n
			oil_n += 1
		_works.append({"kind": kind, "idx": idx, "secs": 0.0, "p": 0.0, "frozen": false, "done": false, "spot": Vector2.ZERO, "stands": {}})
	var spots: Dictionary = d.works.spots() if d.works != null else {}
	var a: Dictionary = d._anchors
	_store = (a.line as Vector2) - (a.facing as Vector2) * STORE_BACK
	var sum := Vector2.ZERO
	for w in _works:
		w.spot = _spot_of(w, spots)
		sum += w.spot
	_centre = sum / float(maxi(_works.size(), 1))
	_side = ((a.line as Vector2) - _centre).normalized() if (a.line as Vector2).distance_to(_centre) > 0.01 else -(a.facing as Vector2)
	if bool(plan.get("complete", false)):
		for i in _works.size():
			_finish(i, true)
		_over = true
		return self
	var n := int(plan.get("builders", builders_for(int(d.muster.host) if d.muster != null else 0)))
	_planned = n
	_enlist(n)
	_view = _View.new().setup(self)
	if d._art != null:
		d._art.add_child(_view)
	if _works.is_empty() or _builders.is_empty():
		_over = true  # nothing to build, or no one to build it
		_release_all()
	else:
		_assign_all()
	return self


## How many builders a host of `h` sends.
static func builders_for(h: int) -> int:
	return clampi(h / BUILDERS_PER, BUILDERS_MIN, BUILDERS_MAX)


## How far work `i` (plan order) is built, 0..1.
func progress(i: int) -> float:
	return float(_works[i].p) if i >= 0 and i < _works.size() else 0.0


## The number of works.
func count() -> int:
	return _works.size()


## True once the building is over: every work whole or frozen, and the builders back with their squads.
func done() -> bool:
	return _over and _builders.is_empty()


## True once no work is still going up (every one whole or frozen); the builders may still be on their way home.
func over() -> bool:
	return _over


## Whether work `i` stopped before it was whole.
func frozen(i: int) -> bool:
	return i >= 0 and i < _works.size() and bool(_works[i].frozen) and not bool(_works[i].done)


## The seconds of the window left (0 once over).
func left() -> float:
	return 0.0 if _over else maxf(BUILD_WINDOW - _t, 0.0)


## The builders now (the Persons), for a test and the view.
func builders() -> Array[Person]:
	var out: Array[Person] = []
	for b in _builders:
		if is_instance_valid(b.p):
			out.append(b.p)
	return out


## What builder `p` carries ("" for nothing; "stakes", "timber" or "pot").
func carrying(p: Person) -> String:
	for b in _builders:
		if b.p == p:
			return String(b.prop)
	return ""


## The post builder `p` left (where he goes back to).
func post_of(p: Person) -> Vector2:
	for b in _builders:
		if b.p == p:
			return b.post
	return Vector2.INF


## The place of the store.
func store() -> Vector2:
	return _store


## The tag over the site: {"at", "words"} while the building goes on, an empty dictionary otherwise.
func tag() -> Dictionary:
	if _over:
		return {}
	var s := ceili(left())
	return {"at": _centre, "words": "WORKS %d:%02d" % [s / 60, s % 60]}


## Step the site `delta` seconds: the builders and their works, then (every look) the freezes and the fire arrows.
func step(delta: float) -> void:
	var t__ := BPFwar_works_site.begin()
	step__war_works_site(delta)
	BPFwar_works_site.add(&"f:war_works_site.step", t__)
	BPFwar_works_site.count(&"nf:war_works_site.step")


func step__war_works_site(delta: float) -> void:
	_t += delta
	if d == null or d.works == null:
		return
	_build(delta)
	if not _flying.is_empty():
		var rest: Array[Dictionary] = []
		for f in _flying:
			f.left = float(f.left) - delta
			if float(f.left) <= 0.0:
				d.fire_arrow_lands(f.at)
			else:
				rest.append(f)
		_flying = rest
	_look_t += delta
	if _look_t >= LOOK:
		_look_t -= LOOK  # (the remainder is kept: a look every LOOK seconds whatever the step)
		_look()


## The site is called off (a new choice, the bench): the builders go back to their squads at once.
func cancel() -> void:
	if d != null and not _builders.is_empty():
		_release_all()
	teardown()


func teardown() -> void:
	if _view != null and is_instance_valid(_view):
		if _view.is_inside_tree():
			_view.queue_free()
		else:
			_view.free()
	_view = null
	_builders.clear()
	d = null


# --- the building ----------------------------------------------------------------------------------------------------------------

func _enlist(n: int) -> void:
	for row: Dictionary in d.builders_enlist(n):
		var j := _builders.size()
		_builders.append({"p": row.p, "from": row.sq, "post": row.post, "state": "idle", "work": -1, "j": j, "since": 0.0, "prop": "", "go": Vector2.INF, "w0": Vector2.ZERO, "lag": 0.0, "rprev": -1.0, "path": PackedVector2Array()})


func _rem(w: Dictionary) -> float:
	return (1.0 - float(w.p)) * float(BUILD_SECONDS[w.kind])


func _open(w: Dictionary) -> bool:
	return not bool(w.done) and not bool(w.frozen)


## Crusade War 4 (Z3): the director's word that ground fell away under some works (WarWorks.fall): one that went down whole is given up where it stands.
func ground_fell() -> void:
	for w in _works:
		if _fell(w):
			w.frozen = true
	_check_over()


func _fell(w: Dictionary) -> bool:
	return d.works != null and d.works.has_fallen(String(w.kind), int(w.idx))


## The work builder `skip` should go to: the open one that would take longest with the hands it has (most seconds left a head), or -1 when none is open.
func _pick(skip: Dictionary) -> int:
	var count := {}
	for b in _builders:
		if b != skip and int(b.work) >= 0 and b.state != "lost":
			count[int(b.work)] = int(count.get(int(b.work), 0)) + 1
	var best := -1
	var best_v := -1.0
	for i in _works.size():
		var w := _works[i]
		if not _open(w):
			continue
		var v := _rem(w) / float(int(count.get(i, 0)) + 1)
		if v > best_v + 0.0001:
			best_v = v
			best = i
	return best


func _assign_all() -> void:
	for b in _builders:
		var i := _pick(b)
		_send(b, i)


## Send builder `b` to fetch a prop for work `i` (to the store first), or home when `i` is -1.
func _send(b: Dictionary, i: int) -> void:
	b.work = i
	b.since = 0.0
	if i < 0:
		_home(b)
		return
	b.state = "store"
	b.prop = ""
	b.go = _walkable(_store + _spread(int(b.j)) * 0.6)
	_go(b, b.go)


## Builder `b` sets out for `g`: the director sends him (his route is made then), and the site notes where from and how much of the route he has left.
func _go(b: Dictionary, g: Vector2) -> void:
	var p: Person = b.p
	b.w0 = p.ground_pos
	d.builder_go(p, g)
	b.lag = 0.0
	b.rprev = _route_left(p, g)
	b.path = p._path


## Whether the route builder `p` walks crosses a cell that has closed since it was made, from the waypoint he walks to on.
func _way_shut(p: Person) -> bool:
	var grid: WalkGrid = d.crowd._grid if d.crowd != null else null
	var path: PackedVector2Array = p._path
	if grid == null or path.is_empty():
		return false
	for k in range(maxi(p._leg - 1, 0), path.size()):
		if not grid.walkable(path[k]):
			return true
	return false


## The length of the route builder `p` has left to `g`: from where he stands to the waypoint he is walking to and on through the route's remaining points (the straight way when he has no route).
func _route_left(p: Person, g: Vector2) -> float:
	var path: PackedVector2Array = p._path
	if path.is_empty():
		return p.ground_pos.distance_to(g)
	var tgt: Vector2 = p._target
	var r := p.ground_pos.distance_to(tgt)
	var prev := tgt
	for k in range(p._leg, path.size()):
		r += prev.distance_to(path[k])
		prev = path[k]
	return r


## A walking builder is held to WALK_FLOOR along his own route: the route he has left is measured every step, and when he has fallen more than PULL_SLACK behind the floor he is moved
## toward the waypoint he is walking to (never beyond it, never off the route; with no route, only along a clear straight way to his goal), by at most WALK_FLOOR x the step. One frame's
## pull is therefore never more than a figure's own step. Stunned, held, frozen or downed builders are not moved and do not gather lag. The lag is at most LAG_MOST, and starts again from 0
## when his route is made anew (the route left jumps then: it is no walk of his). A pull moves his feet too: his walk cycle runs on by the time his own pace takes over that ground, so
## the body never glides faster than the legs walk (I1).
func _pull(b: Dictionary, delta: float) -> void:
	var p: Person = b.p
	var r := _route_left(p, b.go)
	var prev := float(b.rprev)
	b.rprev = r
	if b.get("path", PackedVector2Array()) != p._path:
		b.path = p._path
		b.lag = 0.0
		return
	if prev < 0.0 or p.state != DummyEnemy.State.WANDER or p.wait > 0.0 or p.is_frozen() or p.is_down():
		return
	var lag := clampf(float(b.lag) + WALK_FLOOR * delta - (prev - r), -PULL_CREDIT, LAG_MOST)
	b.lag = lag
	if lag <= PULL_SLACK:
		return
	var routed := not (p._path as PackedVector2Array).is_empty()
	var aim: Vector2 = p._target if routed else (b.go as Vector2)
	var way := aim - p.ground_pos
	var dist := way.length()
	if dist < 0.0001:
		return
	var m := minf(minf(lag - PULL_SLACK, WALK_FLOOR * delta), dist)
	var to := p.ground_pos + way / dist * m
	var grid: WalkGrid = d.crowd._grid if d.crowd != null else null
	if grid != null and (not grid.walkable(to) or (not routed and not grid.clear_line(p.ground_pos, aim))):  # (no route: only when the whole straight way to his goal is clear, as said above; I1)
		return
	p.ground_pos = to
	p._anim += m / maxf(p.walk_speed, 0.1)  # (his stride covers the pull: the legs walk the ground the body goes)
	p._sync_position()
	pulls += 1
	pulled += m
	b.lag = lag - m
	b.rprev = r - m


func _spread(j: int) -> Vector2:
	var across := Vector2(-_side.y, _side.x)
	return across * float((j % 3) - 1) * 0.8 + _side * float(j / 3) * 0.5


func _walkable(g: Vector2) -> Vector2:
	var grid: WalkGrid = d.crowd._grid if d.crowd != null else null
	if grid != null:
		var w := grid.nearest_walkable(g)
		if w != Vector2.INF:
			return w
	return g


## Where builder number `j` stands to work on `w` (its place along the row, the barricade, or round the pot), on our side of it.
func _stand(w: Dictionary, j: int) -> Vector2:
	var key := j % 3
	if w.stands.has(key):
		return w.stands[key]
	var spots: Dictionary = d.works.spots()
	var pt := Vector2.ZERO
	match String(w.kind):
		"stakes":
			var s: PackedVector2Array = spots.stakes
			pt = s[0].lerp(s[1], 0.2 + 0.3 * float(key)) + _side * 0.8
		"barricade":
			var s: PackedVector2Array = spots.barricade
			pt = s[0].lerp(s[1], 0.2 + 0.3 * float(key)) + _side * 0.8
		_:
			var across := Vector2(-_side.y, _side.x)
			pt = (w.spot as Vector2) + _side * 0.9 + across * float(key - 1) * 0.7
	pt = _walkable(pt)
	w.stands[key] = pt
	return pt


func _spot_of(w: Dictionary, spots: Dictionary) -> Vector2:
	if spots.is_empty():
		return Vector2.ZERO
	match String(w.kind):
		"stakes":
			var s: PackedVector2Array = spots.stakes
			return (s[0] + s[1]) * 0.5
		"barricade":
			var s: PackedVector2Array = spots.barricade
			return (s[0] + s[1]) * 0.5
	return (spots.oil as Array)[int(w.idx)]


func _build(delta: float) -> void:
	var live: Array[Dictionary] = []
	for b in _builders:
		var p: Person = b.p if is_instance_valid(b.p) else null
		if p == null or not p.is_alive():
			continue  # a builder who fell: the squad he was moved into counted him
		live.append(b)
	_builders = live
	_shut_t -= delta
	var shut_look := _shut_t <= 0.0
	if shut_look:
		_shut_t = LOOK
	for b in _builders:
		var p: Person = b.p
		b.since = float(b.since) + delta
		if String(b.state) == "lost":
			continue
		if String(b.state) in ["store", "carry", "home"]:
			if shut_look and _way_shut(p):
				_go(b, b.go)  # (the way ahead has closed since his route was made, a stamp or rubble: a new one from where he stands, now, not when he walks into it)
			_pull(b, delta)
		if p.mind != Person.Mind.POST or (float(b.since) > WALK_LIMIT and String(b.state) != "work"):
			b.state = "lost"  # scared off his work (or stuck on the way): back to his squad
			continue
		match String(b.state):
			"home":
				# on his way back to his post: the squad takes him in when he is there, or at once when Halcyon is near
				if p.ground_pos.distance_to(b.go) <= AT_STAND or d.halcyon_near(p.ground_pos, HOME_ALARM) > 0:
					b.state = "lost"
			"store":
				if int(b.work) >= 0 and not _open(_works[int(b.work)]):
					_send(b, _pick(b))
				elif p.ground_pos.distance_to(b.go) <= AT_STAND:
					b.prop = String(PROPS[_works[int(b.work)].kind])
					b.state = "carry"
					b.since = 0.0
					b.go = _stand(_works[int(b.work)], int(b.j))
					_go(b, b.go)
			"carry":
				var w: Dictionary = _works[int(b.work)]
				if not _open(w):
					_send(b, _pick(b))  # (the work is done or frozen: take the prop back and help elsewhere)
				elif p.ground_pos.distance_to(b.go) <= AT_STAND:
					b.state = "work"
					b.since = 0.0
					b.prop = ""  # (the load is set down: now the hammer)
					p.stand_face = ((w.spot as Vector2) - p.ground_pos).normalized()
			"work":
				var w: Dictionary = _works[int(b.work)]
				if not _open(w):
					_send(b, _pick(b))
					continue
				if p.state != DummyEnemy.State.WANDER or p.wait > 0.0 or p.is_frozen() or p.is_down():
					continue  # (stunned, held or down: no hammer)
				w.secs = float(w.secs) + delta
				w.p = clampf(float(w.secs) / float(BUILD_SECONDS[w.kind]), 0.0, 1.0)
				d.works.lay(String(w.kind), int(w.idx), float(w.p))
				if float(w.p) >= 1.0:
					_finish(int(b.work), false)
	_sweep()
	if _over:
		return
	_knock_t += delta
	if _knock_t >= KNOCK_EVERY:
		_knock_t -= KNOCK_EVERY
		for b in _builders:
			if String(b.state) == "work":
				d.works_cue(WarSound.WORKS_KNOCK, (b.p as Person).ground_pos)
				break
	if _t >= BUILD_WINDOW:
		for w in _works:
			if _open(w):
				w.frozen = true
	_check_over()


func _finish(i: int, whole: bool) -> void:
	var w := _works[i]
	w.done = true
	w.p = 1.0
	if whole and d.works != null:
		d.works.lay(String(w.kind), int(w.idx), 1.0)
	elif d.works != null:
		d.works_cue(WarSound.WORKS_KNOCK, w.spot)


## Every work whole or frozen: the building is over; the builders go home (and a half-built work is told).
func _check_over() -> void:
	if _over:
		return
	for w in _works:
		if _open(w):
			return
	_over = true
	var half := false
	for w in _works:
		half = half or not (bool(w.done) or _fell(w))
	if half:
		d.works_told("THE WORKS STAND HALF-BUILT")
	for b in _builders:
		_home(b)


## Builder `b` is done: he hurries back to his post, and his squad takes him in there.
func _home(b: Dictionary) -> void:
	b.state = "home"
	b.prop = ""
	b.work = -1
	b.since = 0.0
	b.go = b.post
	_go(b, b.go)


## The builders who are done (or gave up) go back to the squads they came from and their posts; the squad takes each in and sends him to a place in its line.
func _sweep() -> void:
	var rest: Array[Dictionary] = []
	for b in _builders:
		if String(b.state) == "lost":
			d.builder_return(b.p, b.from, b.post)
		else:
			rest.append(b)
	_builders = rest


func _release_all() -> void:
	for b in _builders:
		b.state = "lost"
	_sweep()


## Every look: a work freezes when Halcyon is at its spot; the fire arrows.
func _look() -> void:
	if not _over:
		for w in _works:
			if _open(w) and d.halcyon_near(w.spot, ARRIVE_STOP) > 0:
				w.frozen = true
		_check_over()
	if d.works == null:
		return
	for spot in d.works.unlit_spots():
		var key := "%d,%d" % [roundi(spot.x * 100.0), roundi(spot.y * 100.0)]
		if _shot.has(key) or d.halcyon_near(spot, WarWorks.OIL_R) < OIL_CROWD or d.ours_near(spot, WarWorks.OIL_R + FIRE_CLEAR):
			continue
		if d.loose_fire_arrow(spot, FIRE_FLIGHT):
			_shot[key] = true
			arrows_loosed += 1
			_flying.append({"at": spot, "left": FIRE_FLIGHT})


# --- the view: props, hammers, the store and the chalk of the works (code-drawn) -----------------------------------------------------

class _View extends Node2D:
	const PLANK := Color("c79a62")
	const PLANK_DARK := Color("6f4c2c")
	const IRON_LIGHT := Color("d0d4dc")
	const POT_BODY := Color("6e5645")
	var site: WarWorksSite
	var _clock := 0.0
	var _redrawn := false

	func setup(s: WarWorksSite) -> _View:
		site = s
		name = "WorksSite"
		z_index = 1  # above the figures, like the shots: the props are in their hands
		return self

	func _process(delta: float) -> void:
		var t__ := BPX172.begin()
		_process__raw(delta)
		BPX172.add(&"p:war_works_site/in", t__)


	func _process__raw(delta: float) -> void:
		_clock += delta
		if _redrawn:
			return
		if site != null and site._over and site._builders.is_empty():
			_redrawn = true  # (one last redraw: the props and the chalk are gone; then nothing more is drawn)
		queue_redraw()

	func _draw() -> void:
		var t__ := BPX172.begin()
		_draw__raw()
		BPX172.add(&"d:war_works_site/in", t__)
		BPX172.count(&"nd:war_works_site/in")


	func _draw__raw() -> void:
		if site == null or site.d == null:
			return
		if not site._over:
			_draw_chalk()
			_draw_store()
		for b in site._builders:
			if is_instance_valid(b.p):
				_draw_builder(b)

	func _draw_store() -> void:
		var s := Iso.ground_to_screen(site._store)
		for i in 3:  # a bundle of stakes, a plank stack and a pot
			var o := Vector2(float(i - 1) * 7.0, float(i % 2) * 2.0)
			draw_line(s + o, s + o + Vector2(2.0, -10.0), PLANK, 2.0)
			draw_line(s + o + Vector2(2.0, -10.0), s + o + Vector2(2.5, -12.0), IRON_LIGHT, 1.5)
		draw_rect(Rect2(s + Vector2(-22.0, -4.0), Vector2(13.0, 3.0)), PLANK)
		draw_rect(Rect2(s + Vector2(-21.0, -7.0), Vector2(13.0, 3.0)), PLANK_DARK)
		draw_rect(Rect2(s + Vector2(-20.0, -10.0), Vector2(13.0, 3.0)), PLANK)
		draw_rect(Rect2(s + Vector2(11.0, -7.0), Vector2(8.0, 7.0)), POT_BODY)
		draw_rect(Rect2(s + Vector2(10.0, -8.0), Vector2(10.0, 2.0)), PLANK)

	## The works' marks on the ground while they are not whole: a dotted line for the row and the barricade, a ring for a pot.
	func _draw_chalk() -> void:
		if site.d.works == null:
			return
		var spots: Dictionary = site.d.works.spots()
		for w in site._works:
			if bool(w.done) or site._fell(w):
				continue
			var col := Color(1.0, 1.0, 1.0, 0.45) if not bool(w.frozen) else Color(1.0, 0.7, 0.4, 0.45)
			if String(w.kind) == "oil":
				var ring := PackedVector2Array()
				for k in 13:
					ring.append(Iso.ground_to_screen((w.spot as Vector2) + Vector2.from_angle(TAU * float(k) / 12.0) * 0.7))
				draw_polyline(ring, col, 1.0)
			else:
				var s: PackedVector2Array = spots.stakes if String(w.kind) == "stakes" else spots.barricade
				var a := Iso.ground_to_screen(s[0])
				var b := Iso.ground_to_screen(s[1])
				var n := maxi(int(a.distance_to(b) / 10.0), 2)
				for k in n:
					if k % 2 == 0 and not (String(w.kind) == "stakes" and site.d.works.row_gone_at((float(k) + 0.5) / float(n))):
						draw_line(a.lerp(b, float(k) / float(n)), a.lerp(b, float(k + 1) / float(n)), col, 1.0)

	func _draw_builder(b: Dictionary) -> void:
		var p: Person = b.p
		var foot := p.foot_px()
		match String(b.prop):
			"stakes":  # a bundle of three stakes on the shoulder
				for k in 3:
					var o := Vector2(float(k - 1) * 2.5, float(k - 1) * 0.5)
					draw_line(foot + Vector2(-4.0, -6.0) + o, foot + Vector2(7.0, -17.0) + o, PLANK, 2.0)
					draw_line(foot + Vector2(7.0, -17.0) + o, foot + Vector2(8.5, -18.5) + o, IRON_LIGHT, 1.5)
			"timber":  # a plank across the shoulder
				draw_line(foot + Vector2(-9.0, -9.0), foot + Vector2(9.0, -16.0), PLANK_DARK, 4.0)
				draw_line(foot + Vector2(-9.0, -10.0), foot + Vector2(9.0, -17.0), PLANK, 2.0)
			"pot":  # a pitch pot held at the chest
				draw_rect(Rect2(foot + Vector2(2.0, -13.0), Vector2(8.0, 7.0)), POT_BODY)
				draw_rect(Rect2(foot + Vector2(1.0, -14.0), Vector2(10.0, 2.0)), PLANK)
		if String(b.state) == "work":
			var phase := _clock * 9.0 + float(int(b.j)) * 1.7  # a hammer going up and down at his hand
			var up := maxf(sin(phase), 0.0)
			var hand := foot + Vector2(7.0, -9.0)
			var head := hand + Vector2(4.0, -10.0 * up - 1.0)
			draw_line(hand, head, PLANK, 2.0)
			draw_rect(Rect2(head + Vector2(-3.0, -2.0), Vector2(6.0, 4.0)), Color(0.1, 0.1, 0.12))
			draw_rect(Rect2(head + Vector2(-2.0, -1.0), Vector2(4.0, 2.0)), IRON_LIGHT)
			if fmod(phase, TAU) > PI and fmod(phase, TAU) < PI + 0.7:  # the blow lands: a flash on the work
				draw_circle(hand + Vector2(5.0, 1.0), 1.5, Color(1.0, 0.9, 0.6, 0.9))
