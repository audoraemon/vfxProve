class_name Herds
extends Node2D
## The living countryside's animals (docs/superpowers/specs/2026-12-29-living-countryside.md), in the DAY and NIGHT looks: sheep and cows in the
## pastures, in place of the ones that only nodded there (TownDecor), and flocks on the open land past the map's edge with a shepherd and a dog
## (FarFarms.flocks()). They graze a few steps at a time, look up, lie down, and now and then move on together; by night most of them sleep.
## A danger near them makes them run, and one that lands on them kills them. Drawing only: they are no structures, no people and no animals of the
## town's pack, nothing counts or reads them, and every number is drawn from their own generator. A herd out of the picture stands still.
## While HouseLife.moving is off (FLOW, --capture, headless) nothing moves. `--country=off`: the old pastures.

const SEED := 90210
## Ground units a second: a grazer's step, a herd on the move, and a frightened one; and how far one goes in one round of the walking clip.
const STEP := {true: 0.3, false: 0.36}
const DRIVE := {true: 0.55, false: 0.7}
const BOLT := {true: 1.9, false: 2.3}
const STRIDE := {true: 0.5, false: 0.34}
## Room round each, ground units.
const ROOM := {true: 0.95, false: 0.56}
const YOUNG_SHARE := 0.22
## Seconds: a graze, a look round, a rest, and between two moves of the herd.
const GRAZE := Vector2(4.0, 11.0)
const LOOK := Vector2(1.6, 3.6)
const REST := Vector2(18.0, 50.0)
const MOVE_ON := Vector2(26.0, 60.0)
## The share of a herd that lies asleep by night, and of the sleepers that breathe letters.
const ASLEEP := 0.8
const DREAMS := 0.4
## A danger kills inside this share of its radius and frightens this far past it.
const KILL_SHARE := 0.5
const FRIGHT := 3.2
const BOLT_FOR := Vector2(2.2, 4.0)
## Frames a second.
const GRAZE_FPS := 7.0
const NIBBLE_FPS := 3.0
const IDLE_FPS := 5.0
const LIE_FPS := 6.0
## The frames of the grazing clip with the head down.
const DOWN := Vector2i(4, 6)
## The shepherd's and the dog's pace, how far from the herd's middle the shepherd stands, and how long he keeps indoors after a fright.
const KEEPER_PACE := 0.85
const DOG_PACE := 1.5
const KEEPER_OFF := 1.1
const INDOORS := 25.0

enum { GRAZING, WALKING, LOOKING, LYING, BOLTING, DEAD }
enum { WAITING, GOING, FLEEING, AWAY, FALLEN }

static var _read := false
static var _off := false

var _herds: Array[Herd] = []
var _rng := RandomNumberGenerator.new()
var _night := false
var _crowd: Crowd


class Beast extends Node2D:
	var sort := ""
	var cow := false
	var size := 1.0
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var state := GRAZING
	var left := 0.0
	var wait := 0.0
	## What it does when it gets there.
	var then := GRAZING
	var pace := 0.0
	var gone := 0.0
	var t := 0.0
	var facing := 1
	var back := false
	var nib := 0
	var asleep := false
	var rising := false
	var dreams := false
	var frame := Vector2i(-1, 0)

	func _draw() -> void:
		FarmStock.draw(self, sort, frame.x, frame.y, facing, size, state == DEAD)
		if dreams and asleep and state == LYING:
			Animal.zzz(self, t, facing, PeopleArt.hd_scale * size)


## The one who keeps a herd, and the dog that goes with them.
class Keeper extends Node2D:
	var design := ""
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	var home := Vector2.INF
	var state := WAITING
	var t := 0.0
	var left := 0.0
	var facing := 0
	var sig := -1

	func anim() -> int:
		if with_crook():
			return PeopleArt.ANIMS.find(&"crook" if state == GOING else &"lean")
		match state:
			GOING: return 1
			FLEEING: return 2
			FALLEN: return 4
		return 0

	## Whether he is drawn with the crook in his hand (else it is painted beside him, over the older art).
	func with_crook() -> bool:
		return state in [WAITING, GOING] and PeopleArt.has_anim(design, PeopleArt.ANIMS.find(&"crook"))

	func _draw() -> void:
		var up := facing >= PeopleArt.Facing.NE
		if with_crook():
			FarFolk.paint(self, design, anim(), facing, t)
			return
		if up and state != FALLEN:
			FarFolk.crook(self, facing)
		FarFolk.paint(self, design, anim(), facing, t)
		if not up and state in [WAITING, GOING]:
			FarFolk.crook(self, facing)


class Dog extends Node2D:
	var breed := Animal.Breed.SHEPHERD
	var at := Vector2.ZERO
	var goal := Vector2.INF
	var state := WAITING
	var gone := 0.0
	var t := 0.0
	var facing := 1
	var back := false
	var sig := -1

	func frame() -> Vector2i:
		var row := Animal.Row.SIT
		var sh := Animal.sheet(breed)
		if sh.is_empty():
			return Vector2i.ZERO
		if state == GOING:
			row = Animal.Row.WALK_NE if back else Animal.Row.WALK_SE
			return Vector2i(row, int(gone / 0.45 * float(sh.frames[row])) % int(sh.frames[row]))
		if t > 6.0 and Animal.has_row(sh, Animal.Row.LOOK):
			row = Animal.Row.LOOK
			return Vector2i(row, int(fmod(t, 6.0) * 5.5) if fmod(t, 6.0) * 5.5 < float(sh.frames[row]) else int(sh.frames[row]) - 1)
		return Vector2i(row, mini(int(t * 8.0), int(sh.frames[row]) - 1))

	func _draw() -> void:
		var f := frame()
		HouseDayLife.draw_animal(self, breed, f.x, f.y, Vector2.ZERO, facing)


class Herd:
	var area := Rect2()
	var beasts: Array[Beast] = []
	var mid := Vector2.ZERO
	var wide := 1.0
	var next := 0.0
	var keeper: Keeper
	var dog: Dog
	## Its place on the screen, for whether it is in the picture.
	var box := Rect2()


static func on() -> bool:
	if not _read:
		_read = true
		_off = "--country=off" in OS.get_cmdline_user_args()
	return not _off and TownLook.active != Town.Look.CURRENT and not City.current().pocket() and not FarmStock.sheet("sheep_white").is_empty()


## In winter (TownSeason) the cows are in the byre; the sheep stay out in their fleece.
static func indoors() -> bool:
	return TownSeason.now == TownSeason.WINTER


## Whether decor piece `d` is one of the old pastures' animals, whose place these have taken.
static func replaces(d: Dictionary) -> bool:
	if not d.kind in [Decor.Kind.SHEEP, Decor.Kind.COW]:
		return false
	for p: Rect2 in City.current().pastures():
		if p.has_point(d.at):
			return true
	return false


func setup(crowd: Crowd = null) -> Herds:
	name = "Herds"
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = SEED
	_night = TownLook.active == Town.Look.NIGHT
	for p: Rect2 in City.current().pastures():
		# Off the fences, whose near sides stand before them.
		var cows := p.position.x > 0.0
		if cows and indoors():
			continue
		_add_herd(Rect2(p.position + Vector2(0.55, 0.55), p.size - Vector2(1.15, 1.15)), cows, 7 if cows else 13)
	for f: Dictionary in FarFarms.flocks():
		if f.cows and indoors():
			continue
		var h := _add_herd(f.area, f.cows, f.count)
		if not _night:
			_add_keeper(h, f)
	_crowd = crowd
	if is_instance_valid(crowd):
		crowd.danger_landed.connect(_on_danger)
	return self


func _exit_tree() -> void:
	if is_instance_valid(_crowd) and _crowd.danger_landed.is_connected(_on_danger):
		_crowd.danger_landed.disconnect(_on_danger)


## Every beast of every herd (TownSounds reads where they are and what they do).
func beasts() -> Array[Beast]:
	var out: Array[Beast] = []
	for h in _herds:
		out.append_array(h.beasts)
	return out


func count() -> int:
	var n := 0
	for h in _herds:
		n += h.beasts.size()
	return n


func _add_herd(area: Rect2, cows: bool, many: int) -> Herd:
	var h := Herd.new()
	h.area = area
	h.wide = minf(minf(area.size.x, area.size.y) * 0.5, sqrt(float(many)) * float(ROOM[cows]) * 0.72)
	h.mid = _place(h, h.wide)
	h.next = _rng.randf_range(6.0, MOVE_ON.y)
	var a := Iso.ground_to_screen(Vector2(area.position.x, area.end.y)).x
	var b := Iso.ground_to_screen(Vector2(area.end.x, area.position.y)).x
	h.box = Rect2(a, Iso.ground_to_screen(area.position).y, b - a, area.size.x * 16.0 + area.size.y * 16.0).grow(48.0)
	_herds.append(h)
	var kinds := FarmStock.COWS if cows else FarmStock.SHEEP
	for i in many:
		var v := Beast.new()
		v.cow = cows
		v.sort = kinds[_rng.randi_range(0, kinds.size() - 1)]
		v.size = FarmStock.YOUNG if _rng.randf() < YOUNG_SHARE else _rng.randf_range(0.94, 1.04)
		v.at = _spot(h, v)
		v.goal = v.at
		v.facing = 1 if _rng.randf() < 0.5 else -1
		v.dreams = _rng.randf() < DREAMS
		h.beasts.append(v)
		var r := _rng.randf()
		if r < (ASLEEP if _night else 0.22):
			_begin(v, LYING)
			v.t = 60.0
			v.asleep = _night
			v.left = _rng.randf_range(REST.x, REST.y) * (4.0 if _night else 1.0) * _rng.randf()
		else:
			v.back = _rng.randf() < 0.3
			_begin(v, GRAZING)
			v.t = _rng.randf_range(0.8, 3.0)
		Moonlit.wear(v)
		_show(v)
		add_child(v)
	return h


func _add_keeper(h: Herd, f: Dictionary) -> void:
	var k := Keeper.new()
	k.design = f.get("keeper", "farmer#moss")
	k.home = f.get("home", Vector2.INF)
	k.at = _keeper_spot(h)
	k.goal = k.at
	k.position = Iso.ground_to_screen(k.at)
	h.keeper = k
	add_child(k)
	if not f.get("dog", false):
		return
	h.dog = Dog.new()
	h.dog.at = k.at + Vector2(0.5, 0.35)
	h.dog.position = Iso.ground_to_screen(h.dog.at)
	add_child(h.dog)


## Where a herd's middle may be, `r` from the edges of its ground.
func _place(h: Herd, r: float) -> Vector2:
	var free := h.area.grow_individual(-minf(r, h.area.size.x * 0.5), -minf(r, h.area.size.y * 0.5), -minf(r, h.area.size.x * 0.5), -minf(r, h.area.size.y * 0.5))
	return free.position + free.size * Vector2(_rng.randf(), _rng.randf())


## A free place for `v` about the herd's middle: the one of several with the most room.
func _spot(h: Herd, v: Beast, about := Vector2.INF, reach := -1.0) -> Vector2:
	var best := v.at if about != Vector2.INF else h.mid
	var most := -1.0
	for i in 9:
		var c := h.mid if about == Vector2.INF else about
		var r := h.wide * 1.25 if reach < 0.0 else reach
		var g := (c + Vector2.from_angle(_rng.randf() * TAU) * r * sqrt(_rng.randf())).clamp(h.area.position, h.area.end)
		var room := INF
		for o in h.beasts:
			if o != v:
				room = minf(room, minf(g.distance_to(o.at), g.distance_to(o.goal)))
		if room >= float(ROOM[v.cow]):
			return g
		if room > most:
			most = room
			best = g
	return best


func _keeper_spot(h: Herd) -> Vector2:
	# Above and beside the herd on the screen, so that nobody stands before him.
	var to := h.mid + Vector2(-0.6, -1.0).normalized() * (h.wide + KEEPER_OFF * 0.5)
	return to.clamp(h.area.position, h.area.end)


func _process(delta: float) -> void:
	if not HouseLife.moving:
		return
	step(minf(delta, 0.1))


func step(dt: float) -> void:
	var view := Rect2()
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		view = get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	for h in _herds:
		if view.has_area() and not view.intersects(h.box):
			continue
		_step_herd(h, dt)


func _step_herd(h: Herd, dt: float) -> void:
	if not _night:
		h.next -= dt
		if h.next <= 0.0:
			_move_on(h)
	for v in h.beasts:
		if v.state != DEAD:
			_step_beast(h, v, dt)
	if h.keeper != null:
		_step_keeper(h, dt)
	if h.dog != null:
		_step_dog(h, dt)


## The whole herd goes on to fresh grass: those that lie get up, each in its own time.
func _move_on(h: Herd) -> void:
	h.next = _rng.randf_range(MOVE_ON.x, MOVE_ON.y)
	var was := h.mid
	for i in 6:
		h.mid = _place(h, h.wide)
		if h.mid.distance_to(was) > h.wide * 0.9:
			break
	var way := (h.mid - was).normalized()
	for v in h.beasts:
		if v.state in [DEAD, BOLTING]:
			continue
		var keep := (v.at - was).limit_length(h.wide * 1.1)
		v.goal = (h.mid + keep).clamp(h.area.position, h.area.end)
		v.goal = _spot(h, v, v.goal, float(ROOM[v.cow]))
		# The ones in front go first.
		v.wait = maxf(0.0, (h.wide - keep.dot(way)) * 0.9) + _rng.randf_range(0.0, 1.6)
		v.then = GRAZING
		v.pace = float(DRIVE[v.cow]) * _rng.randf_range(0.88, 1.12)
		if v.state == LYING:
			v.left = minf(v.left, v.wait)
			v.wait = 0.0
		else:
			_begin(v, WALKING)
	if h.keeper != null and h.keeper.state == WAITING:
		h.keeper.goal = _keeper_spot(h)
		h.keeper.state = GOING
	if h.dog != null:
		h.dog.goal = Vector2.INF
		h.dog.state = GOING


func _begin(v: Beast, state: int) -> void:
	v.state = state
	v.t = 0.0
	v.asleep = false
	v.rising = false
	match state:
		GRAZING: v.left = _rng.randf_range(GRAZE.x, GRAZE.y)
		LOOKING: v.left = _rng.randf_range(LOOK.x, LOOK.y)
		LYING: v.left = _rng.randf_range(REST.x, REST.y) * (4.0 if _night else 1.0)


## What a grazer does next: mostly a few steps on to the next tuft.
func _next(h: Herd, v: Beast) -> void:
	var r := _rng.randf()
	v.then = GRAZING
	if r < 0.2:
		v.then = LOOKING
	elif r < (0.7 if _night else 0.3):
		v.then = LYING
	v.pace = float(STEP[v.cow]) * _rng.randf_range(0.85, 1.15)
	v.wait = 0.0
	var far := float(ROOM[v.cow]) * _rng.randf_range(0.6, 1.5)
	v.goal = _spot(h, v, v.at.lerp(h.mid, 0.25), far)
	if v.then != GRAZING and v.back:
		# These are painted from the front only: it comes round as it walks.
		v.goal = (v.at + Vector2(0.35 + _rng.randf() * 0.2, 0.1) if _rng.randf() < 0.5 else v.at + Vector2(0.1, 0.35 + _rng.randf() * 0.2)).clamp(h.area.position, h.area.end)
	elif v.then != GRAZING:
		_begin(v, v.then)
		return
	_begin(v, WALKING)


func _step_beast(h: Herd, v: Beast, dt: float) -> void:
	v.t += dt
	match v.state:
		WALKING, BOLTING:
			if v.wait > 0.0:
				v.wait -= dt
				v.t = 0.0
			else:
				_walk(h, v, dt)
		GRAZING, LOOKING, LYING:
			v.left -= dt
			if v.left <= 0.0 and v.state == LYING and not v.rising:
				v.rising = true  # it gets up again: the clip runs back
				v.asleep = false
				v.t = -_rise(v)
			elif v.left <= 0.0 and (v.state != LYING or v.t >= 0.0):
				if v.state == LYING and v.then == GRAZING and v.goal.distance_to(v.at) > 0.3:
					_begin(v, WALKING)
				else:
					_next(h, v)
	_show(v)


## How long one takes to lie down or get up.
func _rise(v: Beast) -> float:
	return float(FarmStock.frames(v.sort, FarmStock.Row.LIE)) / LIE_FPS


func _walk(h: Herd, v: Beast, dt: float) -> void:
	var to := v.goal - v.at
	var far := to.length()
	var pace := v.pace if v.state == WALKING else float(BOLT[v.cow])
	if v.size < 0.8:
		pace *= 1.12
	if v.state == BOLTING:
		v.left -= dt
	if far <= pace * dt or (v.state == BOLTING and v.left <= 0.0):
		if far <= pace * dt:
			v.at = v.goal
		var was := v.state
		_begin(v, LOOKING if was == BOLTING and not v.back else (GRAZING if was == BOLTING else v.then))
		return
	var dir := to / far
	# Round the others, not through them.
	for o in h.beasts:
		if o == v or o.state == DEAD:
			continue
		var d := v.at - o.at
		var near := d.length()
		var room := float(ROOM[v.cow]) * 0.8
		if near < room and near > 0.001 and d.dot(dir) < 0.0:
			var side := Vector2(-dir.y, dir.x)
			dir += side * signf(side.dot(d) + 0.0001) * (1.0 - near / room) * 1.3
	dir = dir.normalized()
	v.at = (v.at + dir * pace * dt).clamp(h.area.position, h.area.end)
	v.gone += pace * dt
	var s := Iso.ground_to_screen(dir)
	if absf(s.x) > 6.0:
		v.facing = 1 if s.x > 0.0 else -1
	if absf(s.y) > 3.0:
		v.back = s.y < 0.0


## The frame it shows now; drawn again only when that changes.
func _show(v: Beast) -> void:
	var f := Vector2i(FarmStock.Row.STILL, 1 if v.back else 0)
	match v.state:
		WALKING, BOLTING:
			if v.wait <= 0.0:
				f.x = FarmStock.Row.WALK_NE if v.back else FarmStock.Row.WALK_SE
				var n := FarmStock.frames(v.sort, f.x)
				f.y = int(v.gone / (float(STRIDE[v.cow]) * v.size * (1.7 if v.state == BOLTING else 1.0)) * n) % maxi(n, 1)
		GRAZING:
			f.x = FarmStock.Row.GRAZE_NE if v.back else FarmStock.Row.GRAZE_SE
			var fall := float(DOWN.x) / GRAZE_FPS
			if v.t < fall:
				f.y = int(v.t * GRAZE_FPS)
			elif v.left < fall:
				f.y = clampi(int(v.left * GRAZE_FPS), 0, DOWN.x)
			else:
				# It bites, and bites again, and now and then it only breathes.
				var beat := int((v.t - fall) * NIBBLE_FPS)
				f.y = DOWN.x + [0, 1, 2, 1, 0, 1, 1, 2][beat % 8] if beat % 11 < 8 else DOWN.x + 1
		LOOKING:
			if not v.back:
				f.x = FarmStock.Row.IDLE
				f.y = int(v.t * IDLE_FPS) % maxi(FarmStock.frames(v.sort, f.x), 1)
		LYING:
			f.x = FarmStock.Row.LIE
			f.y = clampi(int(absf(v.t) * LIE_FPS), 0, FarmStock.frames(v.sort, f.x) - 1)
	v.position = Iso.ground_to_screen(v.at)
	var zzz := v.dreams and v.asleep and v.state == LYING
	var beat := int(v.t * Animal.Z_FPS) if zzz else 0
	if f != v.frame or beat != v.nib:
		v.frame = f
		v.nib = beat
		v.queue_redraw()


# ---- the shepherd and the dog ----

func _step_keeper(h: Herd, dt: float) -> void:
	var k := h.keeper
	k.t += dt
	match k.state:
		GOING, FLEEING:
			var to := k.goal - k.at
			var pace := KEEPER_PACE * (2.6 if k.state == FLEEING else 1.0) * dt
			if to.length() <= pace:
				k.at = k.goal
				k.t = 0.0
				if k.state == FLEEING:
					k.state = AWAY
					k.left = INDOORS
				else:
					k.state = WAITING
					k.facing = FarFolk.turned(Iso.ground_to_screen(h.mid - k.at), k.facing)
			else:
				k.at += to.normalized() * pace
				k.facing = FarFolk.turned(Iso.ground_to_screen(to), k.facing)
		AWAY:
			k.left -= dt
			if k.left <= 0.0:
				k.state = GOING
				k.goal = _keeper_spot(h)
				if h.dog != null:
					h.dog.state = GOING
	k.visible = k.state != AWAY
	k.position = Iso.ground_to_screen(k.at)
	var a := k.anim()
	var n := int(k.t * PeopleArt.FPS_AT[a])
	var sig := a * 10000 + k.facing * 1000 + n % 1000
	if sig != k.sig:
		k.sig = sig
		k.queue_redraw()


## The dog runs behind whoever is farthest from where the herd is going, until all are there; then it sits down by the shepherd. It flees
## with the shepherd and comes back with them; beside one who has fallen it stays.
func _step_dog(h: Herd, dt: float) -> void:
	var d := h.dog
	d.t += dt
	var pace := DOG_PACE
	var with: bool = h.keeper.state in [FLEEING, AWAY, FALLEN]
	if h.keeper.state == FLEEING:
		pace = KEEPER_PACE * 2.8
	d.visible = h.keeper.state != AWAY or d.state == GOING
	if d.state == GOING:
		var last: Beast = null
		var most := h.wide * 1.35
		for v in h.beasts:
			if not with and v.state == WALKING and v.wait <= 0.0 and v.at.distance_to(h.mid) > most:
				most = v.at.distance_to(h.mid)
				last = v
		var to := h.keeper.at + Vector2(0.5, 0.35) if last == null else last.at + (last.at - h.mid).normalized() * 0.75
		if last != null or h.area.has_point(h.keeper.at):
			to = to.clamp(h.area.position, h.area.end)
		var way := to - d.at
		if way.length() < 0.12:
			if last == null and not h.keeper.state in [GOING, FLEEING]:
				d.state = WAITING
				d.t = 0.0
				d.facing = 1
		else:
			pace = minf(pace, 0.5 + way.length() * 1.4)
			d.at += way.normalized() * minf(pace * dt, way.length())
			d.gone += pace * dt
			var s := Iso.ground_to_screen(way)
			if absf(s.x) > 4.0:
				d.facing = 1 if s.x > 0.0 else -1
			d.back = s.y < 0.0
	d.position = Iso.ground_to_screen(d.at)
	var f := d.frame()
	var sig := f.x * 1000 + f.y * 10 + (1 if d.facing > 0 else 0)
	if sig != d.sig:
		d.sig = sig
		d.queue_redraw()


# ---- dangers ----

func _on_danger(_key: String, points: Array, radius: float) -> void:
	for h in _herds:
		for g: Vector2 in points:
			if not h.area.grow(radius + FRIGHT).has_point(g):
				continue
			_frighten(h, g, radius)


func _frighten(h: Herd, from: Vector2, radius: float) -> void:
	for v in h.beasts:
		if v.state == DEAD:
			continue
		var far := v.at.distance_to(from)
		if far <= radius * KILL_SHARE:
			v.state = DEAD
			v.frame = Vector2i(FarmStock.Row.STILL, 0)
			v.queue_redraw()
		elif far <= radius + FRIGHT:
			var away := (v.at - from).normalized() if far > 0.01 else Vector2.from_angle(_rng.randf() * TAU)
			v.goal = v.at + away.rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(2.5, 5.0)
			# Against the fence it runs along it.
			var held := v.goal.clamp(h.area.position, h.area.end)
			if held.distance_to(v.at) < 0.6:
				held = _place(h, 0.3)
			_begin(v, BOLTING)
			v.goal = held
			v.wait = _rng.randf_range(0.0, 0.25)
			v.left = _rng.randf_range(BOLT_FOR.x, BOLT_FOR.y)
	var k := h.keeper
	if k == null or k.state in [AWAY, FALLEN]:
		return
	var far := k.at.distance_to(from)
	if far <= radius * KILL_SHARE:
		k.state = FALLEN
		k.t = 0.0
	elif far <= radius + FRIGHT + 1.5:
		k.state = FLEEING
		k.t = 0.0
		k.goal = k.home if k.home != Vector2.INF else k.at + (k.at - from).normalized() * 6.0
	if h.dog != null and k.state in [FLEEING, FALLEN]:
		h.dog.state = GOING
