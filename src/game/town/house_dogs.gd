class_name HouseDogs
extends Node2D
const BPX123 := preload("res://src/core/bench_prof.gd")
## House Life (docs/superpowers/specs/2026-12-01-kak-house-life-design.md): the dog at the door (section 9), a visual-only dog per
## hashed dwelling (1 in 3, ArtKit.hash01) that follows its family's story. It draws from the town dogs' painted sheets
## (Animal.sheet(), one of Animal.DOGS by hash) but is no Animal: it never enters the crowd, the field or any mission count.
##   - While the family lives there it sits at the door point (by night it lies there).
##   - When a resident flees (Person.Mind.FLEE) it trots after the first one, and is gone when they escape.
##   - When the family dies (or every living resident has escaped) it is gone for good.
##   - When a power lands near (HouseDayLife.reaches()), or the house falls, it runs off and returns AWAY_FOR seconds after.
## Town.attach_houses() makes it in the DAY and NIGHT looks while HouseLife.on. While HouseLife.moving is off (FLOW, --capture,
## headless) nothing moves: each dog sits at its door as at t = 0.

## The salt of the pick, and its share of the dwellings.
const SALT_DOG := 14
const SHARE_DOG := 1.0 / 3.0
## Seconds a dog stays away after a fright (counted from the power landing).
const AWAY_FOR := 20.0
## Ground units a second: trotting after someone or back to the door, and running off; how long it runs, and how close it follows.
const TROT := 1.4
const RUN_SPEED := 2.4
const RUN_TIME := 1.4
const FOLLOW_GAP := 0.6
## How often the families are read, and how often a dog at the door does something (a sniff, a scratch).
const POLL := 0.25
const FIDGET := 9.0
const WALK_FPS := 8.0

enum State { DOOR, FOLLOW, RUN, AWAY, BACK, GONE }

var registry: HouseRegistry
var town: Town
var _dogs: Array[Dog] = []
var _by := {}
var _poll := 0.0
var _clock := 0.0
var _night := false


## One dog of one house.
class Dog:
	var s: Structure
	var seed := 0
	var breed := Animal.Breed.HOUND
	var state := State.DOOR
	## Ground point.
	var pos := Vector2.ZERO
	var door := Vector2.ZERO
	var target: Person
	var run_dir := Vector2(0.0, 1.0)
	var run_left := 0.0
	var away := 0.0
	var facing := 1
	var back := false
	var walk_t := 0.0
	var node: DogNode
	var sig := -1

	## Whether it is drawn: not while it is away or gone.
	func present() -> bool:
		return state != State.AWAY and state != State.GONE


## The node a dog is drawn in: at its feet, so the world's y-sort places it among the people.
class DogNode extends Node2D:
	var dogs: HouseDogs
	var dog: Dog

	func _draw() -> void:
		var t__ := BPX123.begin()
		_draw__raw()
		BPX123.add(&"d:house_dogs/in", t__)
		BPX123.count(&"nd:house_dogs/in")


	func _draw__raw() -> void:
		dogs._draw_dog(self, dog)


func setup(reg: HouseRegistry, town_: Town) -> HouseDogs:
	registry = reg
	town = town_
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_night = town != null and town.look == Town.Look.NIGHT
	if registry == null:
		return self
	for s in registry.houses():
		if not registry.is_dwelling(s) or not picked(s):
			continue
		var d := Dog.new()
		d.s = s
		d.seed = HouseDayLife.seed_of(s)
		d.breed = Animal.DOGS[ArtKit.pick(d.seed, 91, Animal.DOGS.size())]
		d.door = registry.door_point(s)
		d.pos = d.door
		d.facing = 1 if ArtKit.hash01(d.seed, 92) < 0.5 else -1
		d.node = DogNode.new()
		d.node.dogs = self
		d.node.dog = d
		add_child(d.node)
		_dogs.append(d)
		_by[s] = d
	if is_instance_valid(registry.crowd):
		registry.crowd.danger_landed.connect(_on_danger)
		registry.crowd.escaped.connect(_on_escaped)
	var env: EnvironmentField = registry.env
	if is_instance_valid(env):
		env.structure_removed.connect(_on_removed)
	_sample()
	_apply(true)
	return self


## Whether `s` has a dog (a hash of the house alone).
static func picked(s: Structure) -> bool:
	return ArtKit.hash01(HouseDayLife.seed_of(s), SALT_DOG) < SHARE_DOG


## The dog of `s`, or null when it has none.
func dog_of(s: Structure) -> Dog:
	return _by.get(s) as Dog


## The dogs that are drawn now.
func present_count() -> int:
	var n := 0
	for d in _dogs:
		n += 1 if d.present() else 0
	return n


func _process(delta: float) -> void:
	var t__ := BPX123.begin()
	_process__raw(delta)
	BPX123.add(&"p:house_dogs", t__)


func _process__raw(delta: float) -> void:
	step(delta)


## Reads the families at POLL, moves each dog by its state (not while HouseLife.moving is off) and redraws the frames that changed.
func step(dt: float) -> void:
	if registry == null or _dogs.is_empty():
		return
	var mdt := dt if HouseLife.moving else 0.0
	_clock += mdt
	_poll -= dt
	var polled := _poll <= 0.0
	if polled:
		_poll = POLL
		_sample()
	for d in _dogs:
		_move(d, mdt)
	_apply(false)


## What each family's story says of its dog.
func _sample() -> void:
	for d in _dogs:
		if d.state == State.GONE:
			continue
		if not is_instance_valid(d.s):
			d.state = State.GONE
			continue
		var st := registry.state(d.s)
		if st == HouseRegistry.State.DEAD or st == HouseRegistry.State.FLED:
			d.state = State.GONE
			continue
		if d.s.destroyed and d.state != State.AWAY and d.state != State.RUN:
			_frighten(d, d.door + Vector2(0.0, -1.0))
		if d.state == State.DOOR or d.state == State.BACK:
			var f := _first_fleeing(d.s)
			if f != null:
				d.target = f
				d.state = State.FOLLOW
		elif d.state == State.FOLLOW:
			if not is_instance_valid(d.target) or not d.target.is_alive() or d.target.mind != Person.Mind.FLEE or d.target.inside:
				d.target = null
				d.state = State.BACK


## The first resident (in the registry's order) who is out of doors and fleeing.
func _first_fleeing(s: Structure) -> Person:
	for p in registry.residents(s):
		if p.is_alive() and p.mind == Person.Mind.FLEE and not p.inside and not p.night_indoors and not p.rest_indoors:
			return p
	return null


func _move(d: Dog, dt: float) -> void:
	match d.state:
		State.FOLLOW:
			if is_instance_valid(d.target):
				_walk_to(d, d.target.ground_pos, dt, FOLLOW_GAP)
		State.RUN:
			d.away -= dt
			d.run_left -= dt
			d.pos += d.run_dir * RUN_SPEED * dt
			_face(d, d.run_dir)
			d.walk_t += dt
			if d.run_left <= 0.0:
				d.state = State.AWAY
		State.AWAY:
			d.away -= dt
			if d.s.destroyed:
				d.away = AWAY_FOR
			elif d.away <= 0.0:
				d.state = State.BACK
		State.BACK:
			if _walk_to(d, d.door, dt, 0.0):
				d.state = State.DOOR
				d.pos = d.door
				d.facing = 1 if ArtKit.hash01(d.seed, 92) < 0.5 else -1
				d.back = false


## Steps `d` toward `to` at TROT, stopping `gap` short of it: whether it is there.
func _walk_to(d: Dog, to: Vector2, dt: float, gap: float) -> bool:
	var v := to - d.pos
	var dist := v.length()
	if dist <= gap + 0.001:
		return true
	var step_ := minf(TROT * dt, dist - gap)
	d.pos += v / dist * step_
	_face(d, v)
	d.walk_t += dt
	return dist - step_ <= gap + 0.001


## Faces the way it goes: right or left on screen, and its back to us when it goes up the screen.
func _face(d: Dog, ground_dir: Vector2) -> void:
	var sv := Iso.ground_to_screen(ground_dir)
	if absf(sv.x) > 0.01:
		d.facing = 1 if sv.x > 0.0 else -1
	d.back = sv.y < -0.01


## Sends `d` running from a power at `from` (ground), back after AWAY_FOR seconds.
func _frighten(d: Dog, from: Vector2) -> void:
	var away := d.pos - from
	away = (away.normalized() * 0.5 + Vector2(0.0, 0.5)).normalized() if away.length() > 0.01 else Vector2(0.0, 1.0)
	d.run_dir = away
	d.run_left = RUN_TIME
	d.away = AWAY_FOR
	d.target = null
	if d.state != State.AWAY:
		d.state = State.RUN
		_face(d, away)


## Positions and redraws the nodes: hidden while a dog is away or gone, redrawn when its frame changes.
func _apply(first: bool) -> void:
	for d in _dogs:
		var show := d.present() and is_instance_valid(d.s)
		if d.node.visible != show:
			d.node.visible = show
		if not show:
			d.sig = -1
			continue
		d.node.position = Iso.ground_to_screen(d.pos)
		var f := _frame_of(d)
		var sig: int = int(f[0]) * 1000 + int(f[1]) * 10 + (1 if d.facing > 0 else 0)
		if sig != d.sig or first:
			d.sig = sig
			d.node.queue_redraw()


## The sheet row and column a dog shows now.
func _frame_of(d: Dog) -> Array:
	if d.state == State.DOOR or d.state == State.AWAY:
		if _night:
			return [Animal.Row.LIE, 99]
		var sh := Animal.sheet(d.breed)
		var pose := Animal.Row.SIT
		var n := 0
		if not sh.is_empty():
			var ph := fposmod(_clock + ArtKit.hash01(d.seed, 93) * FIDGET, FIDGET)
			var fidget: int = [Animal.Row.IDLE, Animal.Row.SNIFF, Animal.Row.SCRATCH][ArtKit.pick(d.seed, 94 + int(_clock / FIDGET), 3)]
			n = int((sh.frames as Array)[fidget])
			if n > 0 and ph < n / 6.0:
				return [fidget, int(ph * 6.0)]
		return [pose, 99]
	var row := Animal.Row.WALK_NE if d.back else Animal.Row.WALK_SE
	return [row, int(d.walk_t * WALK_FPS)]


func _draw_dog(c: Node2D, d: Dog) -> void:
	var f := _frame_of(d)
	var col: int = f[1]
	if col != 99 and f[0] in [Animal.Row.WALK_SE, Animal.Row.WALK_NE]:
		var n := int((Animal.sheet(d.breed).get("frames", [0, 0, 0]) as Array)[f[0]])
		col = col % maxi(n, 1)
	HouseDayLife.draw_animal(c, d.breed, f[0], col, Vector2.ZERO, d.facing)


func _on_danger(_key: String, points: Array, radius: float) -> void:
	for d in _dogs:
		if d.state == State.GONE or not is_instance_valid(d.s) or not HouseDayLife.reaches(d.s, points, radius):
			continue
		var nearest := Vector2.INF
		for g: Vector2 in points:
			if nearest == Vector2.INF or g.distance_squared_to(d.pos) < nearest.distance_squared_to(d.pos):
				nearest = g
		_frighten(d, nearest)


## Someone escaped the town: the dog that trotted after them goes with them.
func _on_escaped(p: Person) -> void:
	for d in _dogs:
		if d.state == State.GONE or d.state == State.AWAY:
			continue
		if d.target == p or (d.target == null and is_instance_valid(p) and p.mind == Person.Mind.FLEE and registry.house_of(p) == d.s):
			d.state = State.GONE
			d.target = null


func _on_removed(s: Structure) -> void:
	var d: Dog = _by.get(s)
	if d == null:
		return
	_by.erase(s)
	_dogs.erase(d)
	d.node.queue_free()
