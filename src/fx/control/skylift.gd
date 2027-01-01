class_name SkyliftFx
extends FxTimeline
## Skylift (Passage, Tier I): a beam takes everything that stands in one place and sets it down in another. Two
## clicks: where it takes from, and where it sets down (extra "to"). A bright blue light stands on the first place for
## T_TAKE; then everything within RADIUS of it is gone from there:
##  - the people -- any role; those inside a building are not reached -- stand at the second place, each as far from
##    its middle as they stood from the first's (DummyEnemy.fold(): a person keeps what it meant to do, and walks on
##    toward it from where it was set down), unhurt;
##  - the animals -- the town's dogs and cats, and a visitor's beasts (AnimalPack, Visitors) -- stand there too, by the
##    same rule (each as far from the second place's middle as it stood from the first's; ground that cannot be walked
##    on takes the nearest open cell), unhurt (animals_at(); Animal.wrap_to(): its way planned again from there, the
##    stuck check started over); one that was only wandering takes the second place as its home, so it roams there and
##    does not walk back -- a running, hunting, following or charmed one runs on to what it was after;
##  - the goods -- the barrels, crates, tables, carts, logs, stone, benches and piles standing there (Decor, GOODS),
##    and the small things built there: a market stall, a stack of crates, a tree (Structure, TAKES; never a wall, a
##    gate or a tower) -- are lifted whole (not broken: no rubble, no fire) and come down at the second place as ONE
##    heap, HEAP across, that lands as a Windfall segment does: whoever stands within KILL_R of its middle is crushed
##    (damage kind stone; not those the beam itself just set down there), what stands within HIT_R takes DAMAGE
##    (stone: no fire), whoever lived on its footprint is pushed clear, and the heap bars the walk grid under it (a
##    structure, role windfall: the engineers' Clear job takes it, the town clears it) until it is cleared, or LIFE.
##    A heap does not land inside a building: it takes the nearest open spot within SHIFT, else the goods are lost.
## A second, shorter light marks the arrival. A lift with only people leaves nothing behind. Quiet, but for the book
## entry's "alarm": a light from the sky is seen.
## Levels (PowerBook "skylift" levels): the circle (RADIUS) grows and the take (T_TAKE) comes sooner, read once a cast
## (lv_radius, lv_t_take; the consts at level 1). Level 5's twist, Stay Put: everyone the beam sets down stands rooted
## where they landed for STAY -- no step of their own (Person.statuses "slow" 0: their pace is nothing), soldiers too;
## they can still be struck, bitten or moved by another power -- and then walks on to what they meant, their own pace
## back as it was (also when the beam is cut short). Animals are not rooted (an animal has no pace to hold): they are set
## down and go on. The heap lands as before.

const RADIUS := 2.5
const T_TAKE := 1.4
const T_SET := 0.6
const KILL_R := 0.5
const HIT_R := 0.8
const DAMAGE := 20.0
## The heap's footprint side, its height as an obstacle, how long it stands untended, and how far from the second
## click it may land when a building stands there.
const HEAP := 1.2
const HEIGHT := 8.0
const LIFE := 120.0
const SHIFT := 1.5
## Stay Put (level 5): how long those set down stand rooted.
const STAY := 10.0
## The decor kinds that are goods to lift, and the small structures.
const GOODS: Array[Decor.Kind] = [
	Decor.Kind.BARREL, Decor.Kind.CRATES, Decor.Kind.TABLE, Decor.Kind.CART, Decor.Kind.LOGS, Decor.Kind.ROCK,
	Decor.Kind.BENCH, Decor.Kind.PILE,
]
const TAKES: Array[Structure.Kind] = [Structure.Kind.MARKET_STALL, Structure.Kind.CRATES, Structure.Kind.TREE]
const KEEP_ROLES: Array[StringName] = [&"wall", &"gate", &"tower"]
## What a lifted small structure comes down as: three pieces each.
const OF_STALL: Array[Decor.Kind] = [Decor.Kind.TABLE, Decor.Kind.CRATES, Decor.Kind.BARREL]
const OF_CRATES: Array[Decor.Kind] = [Decor.Kind.CRATES, Decor.Kind.CRATES, Decor.Kind.CRATES]
const OF_TREE: Array[Decor.Kind] = [Decor.Kind.LOGS, Decor.Kind.LOGS, Decor.Kind.LOGS]
## How many pieces lie flat before the rest are thrown on top (WindfallFx.heap_for's BASE).
const BASE := 4
## The fall of the goods, on screen: they tumble up into the first column over the last RISE s before the take, and
## come down out of the second from DROP_H px up, each FALL in the air, STAGGER apart.
const RISE := 0.5
const FALL := 0.35
const STAGGER := 0.02
const DROP_H := 260.0
## The sky's light on the walls round it.
const BLUE := Color(0.20, 0.29, 0.38)
## A thread of light marks the second place this long before the take.
const T_OPEN := 0.3
const SH_BEAM := preload("res://shaders/lift_beam.gdshader")
const TALL := 640.0
## How high the two rings of runes hang round it, px.
const BANDS := Vector2(128, 205)
## The small stones pulled up in it, lit by it.
const LOOSE := [Color(0.86, 0.90, 0.94), Color(0.66, 0.71, 0.79), Color(0.47, 0.52, 0.62)]
## How far the glow of its white heart reaches, against the beam's own breadth (the beam is as wide as the circle it takes).
const HEART := 0.36
## Those taken turn to light over this long before the take, and back where they are set down.
const T_LIGHT := 0.45
const PALE := [Color(0.27, 0.56, 0.92), Color(0.46, 0.75, 0.97), Color(0.70, 0.89, 0.99), Color(0.89, 0.96, 0.98)]

## This cast's circle and take time at its ability level (RADIUS and T_TAKE at level 1).
var lv_radius := RADIUS
var lv_t_take := T_TAKE
## How long this cast's heap stands untended: LIFE, or less where the director says (MissionDirector.seal_life()).
var life := LIFE
## Stay Put: whether this cast roots those it sets down, and until when (effect clock; -1 before the take).
var stay_put := false
var rooted_until := -1.0

## Where it sets them down; how many people it took; the goods it took ([{kind, at, seed, scale, lift}] as they lie
## at the second place, WindfallFx.heap_for's shape); how many the heap crushed; the heap itself (null when there
## were no goods, where it could not land, or once it is gone).
var to := Vector2.ZERO
var taken := 0
## How many animals it took.
var taken_animals := 0
var goods: Array = []
var crushed := 0
var heap: Structure = null

var _land := Vector2.INF
var _seed := 0
var _heap_node: Node2D
var _beam: Array[QuadFx] = []
var _beam_to: Array[QuadFx] = []
## The goods seen rising, with their places at the first click (set before the take, for the drawing).
var _rising: Array = []
## Stay Put: those rooted now, by instance id -> [Person, the "slow" they had before (or null)].
var _rooted := {}


## Whom a lift at `at` would take (within `r`: RADIUS, or a cast's lv_radius).
static func lifted_at(field: EnemyField, at: Vector2, r := RADIUS) -> Array:
	var out: Array = []
	for e in field.in_radius(at, r):
		var p := e as Person
		if p != null and p.inside:
			continue
		out.append(e)
	return out


## Which animals a lift at `at` would take (within `r`): the town's pack and every visitor's beasts, living.
static func animals_at(crowd: Crowd, at: Vector2, r := RADIUS) -> Array[Animal]:
	var out: Array[Animal] = []
	if crowd == null:
		return out
	if crowd.animals != null:
		out.append_array(crowd.animals.in_radius(at, r))
	for v in crowd.visitors:
		if not is_instance_valid(v):
			continue
		for a in v.living():
			if a.ground_pos.distance_to(at) <= r:
				out.append(a)
	return out


## What a lift at `at` would take besides the people: the Decor goods (GOODS) standing within RADIUS, and the small
## structures (TAKES, standing, not a fortification's) whose footprint reaches into the circle (of `r`: RADIUS, or a
## cast's lv_radius).
static func goods_at(env: EnvironmentField, at: Vector2, r := RADIUS) -> Array:
	var out: Array = []
	for d in env.decor():
		if is_instance_valid(d) and not d.sprite_only and d.kind in GOODS and d.at.distance_to(at) <= r:
			out.append(d)
	for s in env.structures():
		if not is_instance_valid(s) or s.destroyed or not s.kind in TAKES or s.role in KEEP_ROLES:
			continue
		if s.distance_to(at) <= r:
			out.append(s)
	return out


## Where a heap aimed at `to` lands: `to` itself on open ground, else the nearest open spot within SHIFT (rings of
## twelve), else nowhere (INF).
static func landing_for(env: EnvironmentField, to: Vector2) -> Vector2:
	if not env.blocked(to, 0.0):
		return to
	var ring := 0.5
	while ring <= SHIFT + 0.001:
		for i in 12:
			var cand := to + Vector2.from_angle(TAU * float(i) / 12.0) * ring
			if not env.blocked(cand, 0.0):
				return cand
		ring += 0.5
	return Vector2.INF


func _build() -> void:
	lv_radius = float(PowerBook.stat(extra, "skylift", "RADIUS", RADIUS))
	lv_t_take = float(PowerBook.stat(extra, "skylift", "T_TAKE", T_TAKE))
	stay_put = PowerBook.twist_at(extra, "skylift")
	to = extra.get("to", origin + Vector2(4.0, 0.0))
	_seed = int(ctx.rng.randi() % 100000)
	_land = landing_for(ctx.env, to)
	if ctx.rules != null and ctx.rules.director != null:
		life = ctx.rules.director.seal_life(LIFE)
	duration = lv_t_take + T_SET + 0.8
	busy = lv_t_take
	at(lv_t_take, _take)
	ctx.play(&"q_skylift", origin)
	if not DominionParts.staged(self):
		return
	at(lv_t_take - RISE, _show_rise)
	# A thread of light comes down on the place and opens into a beam; its light lies over the whole circle it will take, and those in it turn to light.
	_beam = _let_down(origin, 0.05)
	_drive(_beam, "wide", 0.05, 1.0, lv_t_take * 0.45, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_drive(_beam, "power", 0.55, 1.0, lv_t_take * 0.9, 0.0, Tween.TRANS_SINE, Tween.EASE_IN_OUT)
	_drive(_beam, "climb", 0.0, 420.0, lv_t_take + 0.3, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	# A ring of runes is written round its edge; two more come off the ground and hang turning about it.
	_drive(_beam, "runes", 0.0, 1.0, lv_t_take * 0.55, lv_t_take * 0.12)
	_drive(_beam, "band_a", 0.0, BANDS.x, lv_t_take * 0.40, lv_t_take * 0.34, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_drive(_beam, "band_b", 0.0, BANDS.y, lv_t_take * 0.40, lv_t_take * 0.52, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	at(lv_t_take - T_OPEN, _show_landing)
	at(lv_t_take - T_LIGHT, func() -> void: _turn_to_light(origin, [], false))
	# Dust and chaff come off the stones and go up it, more and more.
	var up := PassageParts.grains(self, ctx.overhead, Iso.ground_to_screen(origin), PixelParticles.Shape.SQUARE, [Color.WHITE, PALE[3], PALE[2], PALE[1]], _seed + 31)
	up.gravity = -120.0
	for i in 8:
		at(lv_t_take * (0.25 + 0.09 * float(i)), func() -> void:
			if is_instance_valid(up):
				up.burst(5 + i * 2, {"radius": FxParts.particle_radius(lv_radius) * 0.9, "speed": Vector2(0, 8), "alt": Vector2(0, 6), "alt_speed": Vector2(20, 120), "life": Vector2(0.6, 1.2), "size": Vector2(1, 2)}))
	# Small stones are pulled off the ground toward the end.
	var loose := PassageParts.grains(self, ctx.overhead, Iso.ground_to_screen(origin), PixelParticles.Shape.CHUNK, LOOSE, _seed + 41)
	loose.gravity = -150.0
	for i in 4:
		at(lv_t_take * (0.50 + 0.12 * float(i)), func() -> void:
			if is_instance_valid(loose):
				loose.burst(5, {"radius": FxParts.particle_radius(lv_radius) * 0.85, "speed": Vector2(0, 5), "alt": Vector2(0, 2), "alt_speed": Vector2(4, 50), "life": Vector2(0.7, 1.1), "size": Vector2(1.5, 3.0)}))
	var light := PassageParts.light(self, origin, lv_radius * 2.2, BLUE)
	light.tween_param("intensity", 0.0, 2.0, lv_t_take, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	light.tween_param("intensity", 2.0, 0.0, 0.3, lv_t_take)
	light.life = lv_t_take + 0.32
	PassageParts.dice(ctx, 2)
	ctx.play(&"lift_beam", origin, -8.0)
	ctx.shake.add_trauma(0.1)


## The beam's light on the ground round `at_ground`, over the whole circle it takes.
func _light_on(at_ground: Vector2) -> QuadFx:
	var q := FxParts.quad(self, SH_BEAM, Vector2.ONE * lv_radius * 3.9, ctx.ground)
	q.position = at_ground
	q.z_index = 3
	q.set_param("middle", Iso.ground_to_screen(at_ground).round())
	q.set_param("radius", lv_radius)
	q.set_param("night", 1.0 if PassageParts.by_night() else 0.0)
	q.set_param("part", 3)
	return q


## A beam let down on `at_ground`, as wide as the circle it takes: its light on the ground, its far half, its heart and its near half, each sorted among the people
## and the houses where it stands.
func _let_down(at_ground: Vector2, open: float) -> Array[QuadFx]:
	var out: Array[QuadFx] = []
	var sp := Iso.ground_to_screen(at_ground).round()
	var half := FxParts.particle_radius(lv_radius)
	out.append(_light_on(at_ground))
	for part: int in [0, 2, 1]:
		var wide := half * HEART if part == 2 else half
		var q := FxParts.quad(self, SH_BEAM, Vector2(wide * 2.0 + 2.0, TALL + wide * 0.5), ctx.world, Vector2(0.5, TALL / (TALL + wide * 0.5)))
		# (Sorted by its far edge, its middle, its near edge; drawn on its foot.)
		var sort := Vector2(0, half * 0.5 * (-1.0 if part == 0 else (1.0 if part == 1 else 0.0))).round()
		q.position = sp + sort
		q.set_param("lift", -sort.y)
		q.set_param("half_px", wide)
		q.set_param("tall", TALL)
		q.set_param("part", part)
		q.set_param("night", 1.0 if PassageParts.by_night() else 0.0)
		out.append(q)
	for q in out:
		q.set_param("wide", open)
	return out


## Drives one number of every piece of a beam.
func _drive(beam: Array[QuadFx], param: StringName, from: float, till: float, seconds: float, delay := 0.0, trans := Tween.TRANS_LINEAR, how := Tween.EASE_IN_OUT) -> void:
	for q in beam:
		if is_instance_valid(q):
			q.tween_param(param, from, till, seconds, delay, trans, how)


## The second place is marked, T_OPEN before the take: a thread of light.
func _show_landing() -> void:
	_beam_to = _let_down(to, 0.03)
	_drive(_beam_to, "power", 0.0, 0.5, T_OPEN * 0.9)
	_drive(_beam_to, "runes", 0.2, 1.0, T_OPEN * 0.9)
	_beam_to[0].set_param("other", Iso.ground_to_screen(origin).round())


## Those at `at_ground` seen as figures of light: `who` (nobody named: whoever the beam would take), turning to light, or `back` from it.
func _turn_to_light(at_ground: Vector2, who: Array, back: bool) -> void:
	var g := Lit.new()
	g.fx = self
	g.middle = at_ground
	g.who = who
	g.back = back
	g.position = Iso.ground_to_screen(at_ground).round() + Vector2(0, FxParts.particle_radius(lv_radius) * 0.5 + 1.0)
	track(g, ctx.world)


## The goods begin to rise into the column (what stands there now; the take itself reads the place again).
func _show_rise() -> void:
	_rising = _pieces_of(goods_at(ctx.env, origin, lv_radius), origin)
	if _rising.is_empty():
		return
	var rise := Rise.new()
	rise.fx = self
	rise.pieces = _rising
	rise.z_index = 6
	track(rise, ctx.overhead)


## Everything is taken, and set down.
func _take() -> void:
	var set_down: Array = []
	var gone: Gone = null
	if DominionParts.staged(self):
		gone = Gone.new()
		gone.z_index = 5
		track(gone, ctx.overhead)
	for e in lifted_at(ctx.field, origin, lv_radius):
		if gone != null:
			gone.add(e)
		if e.fold(to + (e.ground_pos - origin)):
			taken += 1
			set_down.append(e)
	for a in animals_at(ctx.crowd, origin, lv_radius):
		if _set_animal(a, to + (a.ground_pos - origin)):
			taken_animals += 1
	var things := goods_at(ctx.env, origin, lv_radius)
	var lifted := _pieces_of(things, origin)
	for thing in things:
		if thing is Decor:
			ctx.env.remove_decor(thing)
		elif thing is Structure:
			ctx.env.remove(thing)  # lifted whole, not broken: no rubble, no incident
	ctx.play(&"lift_take", to, -4.0)
	if not lifted.is_empty() and _land != Vector2.INF:
		goods = _heap_of(lifted, _land)
		_drop(set_down)
	if stay_put:
		_root(set_down)
	if not DominionParts.staged(self):
		return
	ctx.flash.call(Color(0.75, 0.9, 1.0, 0.22), 0.25)
	ctx.impact.hitstop(0.05)
	ctx.impact.aberration(2.0, 0.3)
	ctx.shake.add_trauma(0.35)
	# Where they stood: the beam draws together into a thread and is gone, and a wave of light runs out over the ground.
	_drive(_beam, "power", 1.7, 0.0, 0.38, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_drive(_beam, "band_a", BANDS.x, 620.0, 0.24, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_drive(_beam, "band_b", BANDS.y, 700.0, 0.20, 0.0, Tween.TRANS_QUAD, Tween.EASE_IN)
	_drive(_beam, "wide", 1.0, 0.04, 0.26, 0.0, Tween.TRANS_CUBIC, Tween.EASE_IN)
	# Where they are set down: the thread bursts open, and they stand in its light as it dies.
	if _beam_to.is_empty():
		_show_landing()
	_drive(_beam_to, "wide", 0.03, 1.0, 0.11, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_drive(_beam_to, "power", 1.35, 0.0, T_SET + 0.25, 0.0, Tween.TRANS_SINE, Tween.EASE_IN)
	_drive(_beam, "runes", 1.0, 0.0, 0.16)
	_beam_to[0].set_param("other", Vector2(-99999, -99999))
	_drive(_beam_to, "band_a", 420.0, 6.0, 0.42, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_drive(_beam_to, "band_b", 620.0, 70.0, 0.5, 0.0, Tween.TRANS_CUBIC, Tween.EASE_OUT)
	_drive(_beam_to, "climb", 200.0, 0.0, T_SET + 0.25)
	_turn_to_light(to, set_down, true)
	for beam: Array[QuadFx] in [_beam, _beam_to]:
		for q in beam:
			if is_instance_valid(q):
				q.life = q.age + T_SET + 0.5
		if not beam.is_empty() and is_instance_valid(beam[0]):
			beam[0].tween_param("wave", 0.1, 1.0, 0.5, 0.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
	PassageParts.dust_ring(self, to, lv_radius * 0.75, _seed + 11)
	for place: Vector2 in [origin, to]:
		var bits := PassageParts.grains(self, ctx.overhead, Iso.ground_to_screen(place), PixelParticles.Shape.STREAK, [PALE[3], PALE[2], PALE[1], PALE[0]], _seed + 21)
		bits.gravity = -60.0 if place == origin else 160.0
		bits.burst(26, {"radius": FxParts.particle_radius(lv_radius) * 0.8, "speed": Vector2(0, 10), "alt": Vector2(4, 120),
			"alt_speed": Vector2(120, 320) if place == origin else Vector2(-60, 40), "life": Vector2(0.35, 0.8), "size": Vector2(1, 2)})
	var light := PassageParts.light(self, to, lv_radius * 2.2, BLUE, 2.0)
	light.tween_param("intensity", 2.0, 0.0, T_SET + 0.4)
	light.life = T_SET + 0.42
	PassageParts.dice(ctx, 4)
	# The goods come down out of the second column onto the heap, one after another, and land in dust and splinters.
	if heap != null:
		var load := Fall.new()
		load.fx = self
		load.z_index = 6
		track(load, ctx.overhead)
		at(t + FALL + STAGGER * float(goods.size()), _show_landed)


## An animal is set down at `want` (or the nearest open cell to it within four; none, and it stays where it was): its
## way is planned again from there; one only wandering or sitting (no prey, no run) makes `want` its home and its goal,
## so it roams there instead of walking back. False when it could not be set down.
func _set_animal(a: Animal, want: Vector2) -> bool:
	var grid: WalkGrid = ctx.crowd._grid if ctx.crowd != null else null
	if grid != null and not grid.walkable(want):
		want = grid.nearest_walkable(want, 4)
		if want == Vector2.INF:
			return false
	var moved := want - a.ground_pos
	if not a.wrap_to(want):
		return false
	if a.state == Animal.State.WANDER or a.state == Animal.State.SIT:
		a.home = want
		a.goal = want
	else:
		a.home += moved
	return true


## The heap lands at `_land`: the blows, then the pile that bars the way. Those the beam set down are not crushed by
## what came with them (`set_down`), but they are pushed clear like anyone else on its footprint.
func _drop(set_down: Array) -> void:
	for e in ctx.field.in_radius(_land, KILL_R):
		var p := e as Person
		if (p != null and p.inside) or set_down.has(e):
			continue
		if ctx.field.kill(e, &"stone", _land):
			crushed += 1
	ctx.env.damage_radius(_land, HIT_R, DAMAGE, &"stone")
	for e in ctx.field.in_radius(_land, HEAP * 0.5 + 0.15):
		var p := e as Person
		if (p != null and p.inside) or not e.is_alive():
			continue
		var off: Vector2 = e.ground_pos - _land
		var out := off.normalized() if off.length() > 0.01 else Vector2(1, 0)
		for d: float in [0.9, 1.2, 1.5]:
			if not ctx.env.blocked(_land + out * d):
				e.ground_pos = _land + out * d
				break
	heap = ctx.env.add_structure(Rect2(_land - Vector2(HEAP, HEAP) * 0.5, Vector2(HEAP, HEAP)), HEIGHT, Structure.Kind.CRATES, &"windfall")
	heap.visible = false
	duration = lv_t_take + life + 0.5
	ctx.play(&"lift_drop", _land, -4.0)


## The last piece is down: the heap lies there (WindfallFx.Heap in the world layer, so people sort round it), in a
## burst of dust and splinters, and the ground jolts.
func _show_landed() -> void:
	if heap == null or not is_instance_valid(heap):
		return
	var h := WindfallFx.Heap.new()
	h.pieces = goods
	h.position = Iso.ground_to_screen(_land)
	_heap_node = track(h, ctx.world)
	var sp := Iso.ground_to_screen(_land)
	FxParts.debris(self, sp, 10, 8.0, Vector2(30, 140), WindfallFx.WOOD, Vector2(1.5, 3.0), true)
	FxParts.debris(self, sp, 6, 6.0, Vector2(20, 90), FxParts.ROCK, Vector2(1.5, 2.5), true)
	FxParts.smoke(self, sp, 10.0, 24.0, 0.3, Vector2(14, 34), Vector2(3, 6), Vector2(0.6, 1.1))
	ctx.shake.add_trauma(0.3)
	ctx.shake.kick(Vector2(0, 3))


func _fx_process(_delta: float) -> void:
	if not _rooted.is_empty() and t >= rooted_until:
		_unroot_all()
	if heap == null:
		return
	# Gone by other hands (the engineers' Clear job, a blast): the goods go with it, and the beam is done.
	if not is_instance_valid(heap) or heap.destroyed or not ctx.env.structures().has(heap):
		heap = null
		_drop_goods()
		_end_by(t + 0.5)
		return
	if t >= lv_t_take + life:
		_remove_heap()


## The heap is taken away (its time is up, or the night ends): the way is open again.
func _remove_heap() -> void:
	if heap != null and is_instance_valid(heap) and ctx.env.structures().has(heap):
		ctx.env.remove(heap)
	heap = null
	_drop_goods()
	_end_by(t + 0.5)


## The beam is done by `time` -- but not before those it rooted walk again.
func _end_by(time: float) -> void:
	duration = minf(duration, time)
	if not _rooted.is_empty():
		duration = maxf(duration, rooted_until + 0.1)


## Stay Put: those set down (people only; the dead and those indoors are not) stand rooted for STAY. Their pace is
## nothing ("slow" 0) until then; what slowed them before is kept, and given back when they walk again.
func _root(set_down: Array) -> void:
	for e in set_down:
		var p := e as Person
		if p == null or not is_instance_valid(p) or p.inside or not p.is_alive():
			continue
		var id := p.get_instance_id()
		if _rooted.has(id):
			continue
		_rooted[id] = [p, null]
		p.hold_pace(get_instance_id(), 0.0)
	if _rooted.is_empty():
		return
	rooted_until = t + STAY
	duration = maxf(duration, rooted_until + 0.1)
	if not DominionParts.staged(self):
		return
	# The place is held: the beam's light stays on the ground they were set down on, drawing in toward its middle, until the hold wears off (one place for
	# them all, however many were set down).
	var pin := _light_on(to)
	pin.set_param("runes", 1.0)
	pin.tween_param("power", 0.0, 0.7, 0.4, 0.35)
	pin.tween_param("power", 0.7, 0.0, 1.2, STAY - 1.2)
	pin.tween_param("climb", 0.0, 900.0, STAY)
	pin.life = STAY + 0.05
	var glow := PassageParts.light(self, to, lv_radius * 1.4, BLUE, 0.6)
	glow.tween_param("intensity", 0.6, 0.0, 1.2, STAY - 1.2)
	glow.life = STAY + 0.05


## The hold is over (STAY is up, or the beam is cut short): each walks again at the pace they had.
func _unroot_all() -> void:
	for id in _rooted.keys():
		var held: Array = _rooted[id]
		var p: Person = held[0] if is_instance_valid(held[0]) else null
		if not is_instance_valid(p):
			continue
		p.free_pace(get_instance_id())
	_rooted.clear()


func _drop_goods() -> void:
	if is_instance_valid(_heap_node):
		_heap_node.queue_free()
	_heap_node = null


## Cut short (FxTimeline.end_now()): the heap goes with it, or it would block the way for good.
func end_now() -> void:
	_unroot_all()
	_remove_heap()
	super()


## Freed with the hold still on (the scene torn down): nobody is left rooted.
func _exit_tree() -> void:
	_unroot_all()
	super()


## The heap pieces the lifted things ([Decor | Structure]) make, lying where they stand about `centre`: a decor piece
## is itself (a pile, its parts), a stall a table, crates and a barrel (OF_STALL), a stack of crates three (OF_CRATES),
## a tree its logs (OF_TREE).
func _pieces_of(things: Array, centre: Vector2) -> Array:
	var out := []
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for thing in things:
		if thing is Decor:
			var d: Decor = thing
			if d.kind == Decor.Kind.PILE:
				if d.parts.is_empty():
					out.append(_piece(Decor.Kind.CRATES, d.at, d.seed_value))
				for p: Dictionary in d.parts:
					out.append(_piece(p.kind, p.at, int(p.seed)))
			else:
				out.append(_piece(d.kind, d.at, d.seed_value))
		elif thing is Structure:
			var s: Structure = thing
			var kinds: Array[Decor.Kind] = OF_TREE if s.kind == Structure.Kind.TREE \
				else (OF_CRATES if s.kind == Structure.Kind.CRATES else OF_STALL)
			for i in kinds.size():
				var spread := Vector2(rng.randf_range(-0.25, 0.25), rng.randf_range(-0.25, 0.25))
				out.append(_piece(kinds[i], s.center() + spread, _seed + i * 13 + out.size()))
	return out


static func _piece(kind: Decor.Kind, at: Vector2, seed_value: int) -> Dictionary:
	return {"kind": kind, "at": at, "seed": seed_value, "scale": float(WindfallFx.SIZE.get(kind, 1.0)) * 0.8, "lift": 0.0}


## The pieces as they come down about `centre`: each where it stood about the first click, drawn in to the heap's
## footprint; the first BASE lie flat, the rest are thrown on top, each at its own size; back to front (seeded: the
## same heap is drawn falling and lying).
func _heap_of(pieces: Array, centre: Vector2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed + 7
	var out := []
	var squeeze := HEAP * 0.42 / lv_radius
	for i in pieces.size():
		var g: Dictionary = pieces[i].duplicate()
		var base := i < BASE
		g.at = centre + ((g.at as Vector2) - origin) * squeeze + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
		g.scale = float(WindfallFx.SIZE.get(g.kind, 1.0)) * (rng.randf_range(0.6, 0.9) if base else rng.randf_range(0.42, 0.7))
		g.lift = 0.0 if base else rng.randf_range(4.0, 14.0)
		g.spin = rng.randf_range(2.0, 4.5) * (1.0 if rng.randf() < 0.5 else -1.0)
		out.append(g)
	out.sort_custom(func(a, b) -> bool:
		var da: Vector2 = a.at
		var db: Vector2 = b.at
		return da.x + da.y + float(a.lift) * 0.05 < db.x + db.y + float(b.lift) * 0.05)
	for i in out.size():
		out[i].leave_t = lv_t_take + STAGGER * float(i)
		out[i].land_t = out[i].leave_t + FALL
	return out


## The goods tumbling up into the first column: over the last RISE before the take each piece leaves its foot,
## turning, drawn in to the beam and up it, smaller as it goes, until the take swallows them.
class Rise extends Node2D:
	var fx: SkyliftFx
	var pieces: Array = []

	func _process(_delta: float) -> void:
		if fx.t >= fx.lv_t_take:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var k := clampf((fx.t - (fx.lv_t_take - RISE)) / RISE, 0.0, 1.0)
		var top := Iso.ground_to_screen(fx.origin) + Vector2(0, -300)
		var i := 0
		for g in pieces:
			var own := clampf(k * 1.3 - 0.3 * ArtKit.hash01(i, 3), 0.0, 1.0)  # each leaves the ground in its own moment
			var foot := Iso.ground_to_screen(g.at)
			var p := Vector2(lerpf(foot.x, top.x, own * own), lerpf(foot.y, top.y, own * own * own))
			var rot := own * (2.5 + 2.0 * ArtKit.hash01(i, 5)) * (1.0 if i % 2 == 0 else -1.0)
			WindfallFx.paint_piece(self, g, p, rot, 1.0 - 0.7 * own)
			i += 1
		draw_set_transform(Vector2.ZERO)


## People as figures of light: on those standing in the beam it climbs from the feet to the head, each in their own moment; off those just set down it drains away.
class Lit extends Node2D:
	var fx: SkyliftFx
	var middle := Vector2.ZERO
	var who: Array = []
	var back := false
	var _age := 0.0
	var _beat := PassageParts.Beat.new()

	func _process(delta: float) -> void:
		_age += delta
		if _age >= T_LIGHT or not is_instance_valid(fx):
			queue_free()
		elif _beat.due(delta):
			queue_redraw()

	func _draw() -> void:
		var k := clampf(_age / T_LIGHT, 0.0, 1.0)
		if back:
			k = 1.0 - maxf(k - 0.2, 0.0) / 0.8
		# (fighters_in_radius(), not lifted_at(): a picture wakes no rank of a battle, only the take does.)
		for e in (who if back else fx.ctx.field.fighters_in_radius(middle, fx.lv_radius)):
			if not is_instance_valid(e) or not e is Person or (e as Person).inside:
				continue
			var p := e as Person
			var sil := ShadowPlayFx.sil_of(p)
			if not sil.has_area() or p.drawn_atlas == null:
				continue
			var own := clampf(k * 1.35 - 0.35 * ArtKit.hash01(p.get_instance_id() % 997, 4), 0.0, 1.0)
			draw_set_transform(((p.get_global_transform() * Transform2D(0.0, p._draw_origin)).origin - global_position).round())
			_lit(p, sil, minf(own + 0.12, 1.0), PALE[1])  # (its rim runs before it)
			_lit(p, sil, own, Color.WHITE)
		draw_set_transform(Vector2.ZERO)


	## The lowest part `k` (0 to 1) of a person's figure in one tone.
	func _lit(p: Person, sil: Rect2, k: float, tone: Color) -> void:
		var high := roundf(absf(p.drawn_dst.size.y) * k)
		if high < 1.0:
			return
		var part := high / absf(p.drawn_dst.size.y)
		var dst := Rect2(p.drawn_dst.position + Vector2(0, p.drawn_dst.size.y * (1.0 - part)), Vector2(p.drawn_dst.size.x, p.drawn_dst.size.y * part))
		draw_texture_rect_region(p.drawn_atlas, dst, Rect2(sil.position + Vector2(0, sil.size.y * (1.0 - part)), Vector2(sil.size.x, sil.size.y * part)), tone)


## Those taken, as they go: figures of light drawn out thin and up the beam, while they themselves already stand elsewhere. add() them before they are moved.
class Gone extends Node2D:
	const LIFE := 0.36
	var _who: Array = []
	var _age := 0.0

	func add(e: Node2D) -> void:
		var p := e as Person
		if p == null or p.drawn_atlas == null:
			return
		var sil := ShadowPlayFx.sil_of(p)
		if sil.has_area():
			_who.append([p.drawn_atlas, sil, p.drawn_dst, (p.get_global_transform() * Transform2D(0.0, p._draw_origin)).origin])

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for i in _who.size():
			var w: Array = _who[i]
			var k := clampf(_age / LIFE * 1.35 - 0.35 * ArtKit.hash01(i, 2), 0.0, 1.0)
			if k >= 1.0:
				continue
			var tone: Color = Color.WHITE if k < 0.7 else PALE[2]  # (they end as a line, not as a fog)
			draw_set_transform(((w[3] as Vector2) + Vector2(0, -k * k * 330.0)).round(), 0.0, Vector2(maxf(1.0 - 1.3 * k, 0.12), 1.0 + 5.0 * k))
			draw_texture_rect_region(w[0], w[2], w[1], tone)
		draw_set_transform(Vector2.ZERO)


## The goods on their way down out of the second column: every piece from the moment it leaves (leave_t) to the
## moment it lands (land_t), falling faster as it comes, turning less, a shadow closing under it.
class Fall extends Node2D:
	var fx: SkyliftFx

	func _process(_delta: float) -> void:
		if fx.goods.is_empty() or fx.t >= float(fx.goods[fx.goods.size() - 1].land_t) + 0.05:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var from := Iso.ground_to_screen(fx._land) + Vector2(0, -DROP_H)
		var flying := []
		for g in fx.goods:
			if fx.t < float(g.leave_t) or fx.t >= float(g.land_t):
				continue
			flying.append(g)
		for g in flying:
			var k := clampf((fx.t - float(g.leave_t)) / FALL, 0.0, 1.0)
			var to := Iso.ground_to_screen(g.at)
			draw_set_transform(to, 0.0, Vector2(1.0, 0.5))
			draw_circle(Vector2.ZERO, 3.0 + 5.0 * k, Color(0.0, 0.0, 0.0, 0.08 + 0.3 * k))
		draw_set_transform(Vector2.ZERO)
		for g in flying:
			var k := clampf((fx.t - float(g.leave_t)) / FALL, 0.0, 1.0)
			var to := Iso.ground_to_screen(g.at) + Vector2(0, -float(g.lift))
			var p := Vector2(lerpf(from.x, to.x, k), lerpf(from.y, to.y, k * k))
			var rot := float(g.spin) * (1.0 - k) * (1.0 - k)
			WindfallFx.paint_piece(self, g, p, rot, 0.5 + 0.5 * smoothstep(0.0, 0.3, k))
		draw_set_transform(Vector2.ZERO)
