class_name RiverLife
extends Node2D
## The living river of the DAY and NIGHT looks: skiffs under oars and barges under a pole that go up and down it in small convoys, a fisher at
## anchor, and families of ducks. A boat goes under the bridges and turns back before a fallen one, hurries off when a danger lands near it and
## sinks when one lands on it; by night none is under way and the ducks sleep. Drawing only: the crews are pictures, no citizens, no mission
## counts them and no rule reads them, and every number comes from their own generator. While HouseLife.moving is off (FLOW, --capture, headless) nothing moves. `--river=off`: the old river.

const DIR := "res://assets/pixellab/river/"
const SEED := 77003
## Where the boats go ({y: the lane's middle, x: its ends}), where the fisher lies (INF: nowhere) and the ducks' waters, ground units.
const WATERS := {
	&"aldermere": {"y": 23.5, "x": Vector2(-29.0, 29.0), "fisher": Vector2(-15.8, 21.5),
		"ducks": [Rect2(-26.0, 20.6, 4.0, 1.0), Rect2(-2.6, 20.7, 3.6, 1.2), Rect2(9.6, 20.6, 3.2, 1.2), Rect2(19.0, 20.8, 6.0, 1.6)]},
	&"capital": {"y": 11.3, "x": Vector2(-39.0, 21.0), "fisher": Vector2(-9.6, 7.4),
		"ducks": [Rect2(-29.0, 6.7, 5.0, 1.4), Rect2(-13.4, 6.7, 2.0, 1.2), Rect2(6.0, 6.7, 2.2, 1.0)]},
}
const LOADS: Array[String] = ["barge_hay", "barge_casks", "barge_sacks"]
const ROWERS: Array[String] = ["laborer", "farmer", "craft_a"]
## Ground units a second; how much faster one in fear goes; the water between two of a convoy; seconds between two convoys.
const PACE := {"skiff": 0.8, "fisher": 0.7, "barge": 0.5}
const HURRY := 1.9
const APART := 8.5
const BETWEEN := Vector2(9.0, 24.0)
## Seconds a stroke of the oars and a push of the pole take, and how many pictures either has.
const STROKE := 1.7
const PUSH := 3.4
const STEPS := 16
## The share of a stroke the blades are in the water, and the rower's frames through it (the arms of a blow).
const PULL := 0.55
const ROWING: Array[int] = [1, 1, 2, 3, 6, 7, 0, 1]
const SWING := 7
## Atlas px of one who sits that the thwart hides.
const SEATED := 5.0
## How far above the waterline the thwart is, px.
const SIT := 5.0
## Bridges are drawn under all that stands (Structure: a flat one's z_index is -1): a boat under one goes below that.
const BENEATH := -2
## A danger sinks inside this share of its radius, and frightens this far past it.
const SINK_SHARE := 0.6
const FRIGHT := 5.0
const SINKING := 3.6
## How far one goes down, px, and by how much its bow goes before its stern.
const DEPTH := 30.0
const TILT := 0.9
## The lane bends this wide round a moored boat, over this many ground units of the river's length.
const CLEAR := 1.2
const BEND := 2.4
## Over this many ground units a boat comes into the picture at the lane's ends.
const FADE := 1.6
const WOOD := Color("a5733c")
const PALE := Color("c4965c")
const FOAM := Color(0.86, 0.93, 0.94, 0.4)
const DUCK := Vector2(18, 16)
const DUCK_AT := Vector2(9, 11)
enum Col { SWIM, LOOK, DIP, TAIL, PREEN, SLEEP, UP, DOWN }

static var _read := false
static var _off := false
static var _table := {}
static var _ducks: Texture2D  # (held here: a picture nobody holds is gone before it is drawn)

var boats: Array[Boat] = []
var ducks: Array[Duck] = []
var _rng := RandomNumberGenerator.new()
var _lane := {}
var _spans: Array[Vector2] = []
var _bridges: Array[Structure] = []
var _moored: Array[Vector2] = []
var _water: TownWater
## The boats' images, which hang in the water and not here.
var _images: Array[Node2D] = []
## What holds them all, lit as the town's decor is.
var _layer: Town.DecorLayer
var _next := 0.0
var _afraid := 0.0
var _night := false


class Boat extends Node2D:
	var kind := ""
	var at := Vector2.ZERO
	## 1: down the river (its bow to the lower right), -1: up it, 0: at anchor.
	var way := 1
	var crew := ""
	var t := 0.0
	var fear := false
	var sunk := -1.0
	var under: Node2D
	var step := -1

	func poled() -> bool:
		return kind.begins_with("barge")

	func _draw() -> void:
		var hull := RiverLife.art(RiverLife._key(self))
		if hull.is_empty():
			return
		if way != 0 and sunk < 0.0:
			RiverLife.wake(self, Vector2.ZERO, way, poled(), step)
		var top := -(hull.anchor as Vector2)
		var share := float(step) / RiverLife.STEPS
		if sunk >= 0.0:
			RiverLife.sinking(self, hull, top)
			return
		draw_texture(hull.tex, top)
		if poled():
			RiverLife.pole(self, crew, way, share)
			draw_texture(hull.front, top)
		elif way == 0:
			RiverLife.angler(self, crew, step)
			draw_texture(hull.front, top)
		else:
			RiverLife.oar(self, way, -1.0, share)
			RiverLife.seated(self, crew, SWING, PeopleArt.Facing.NW if way > 0 else PeopleArt.Facing.SE, ROWING[int(share * 8.0) % 8], Vector2(0, -SIT))
			draw_texture(hull.front, top)
			RiverLife.oar(self, way, 1.0, share)


class Duck extends Node2D:
	## 0 a drake, 1 a hen, 2 a duckling.
	var sort := 0
	var area := Rect2()
	var at := Vector2.ZERO
	var goal := Vector2.ZERO
	## The one a duckling swims after, and its place in the row.
	var lead: Duck
	var nth := 0
	var col := Col.SWIM
	var left := 0.0
	var fear := 0.0
	var t := 0.0
	var flip := false
	var sig := -1

	func _draw() -> void:
		var tex := RiverLife.ducks_sheet()
		if tex == null:
			return
		if fear > 0.0 or (col == Col.SWIM and at.distance_squared_to(goal) > 0.01):
			var back := 1.0 if flip else -1.0
			for i in 2:
				draw_rect(Rect2(Vector2(back * (6.0 + i * 3.0), float(i) - 1.0).round(), Vector2(2, 1)), FOAM)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(-DUCK_AT, DUCK), Rect2(Vector2(col, sort) * DUCK, DUCK))


static func on() -> bool:
	if not _read:
		_read = true
		_off = "--river=off" in OS.get_cmdline_user_args()
	return not _off and TownLook.active != Town.Look.CURRENT and not City.current().pocket() and ducks_sheet() != null


static func ducks_sheet() -> Texture2D:
	if _ducks == null and ResourceLoader.exists(DIR + "ducks.png"):
		_ducks = load(DIR + "ducks.png")
	return _ducks


## {tex, front, anchor, size} of a hull ("skiff_down"), empty without its art.
static func art(key: String) -> Dictionary:
	if _table.is_empty():
		var f := FileAccess.open(DIR + "boats.json", FileAccess.READ)
		var d: Dictionary = JSON.parse_string(f.get_as_text()) if f != null else {}
		for k: String in d:
			var low := Image.create((d[k].low as Array).size(), 1, false, Image.FORMAT_R8)
			for x in low.get_width():
				low.set_pixel(x, 0, Color(float(d[k].low[x]) / 255.0, 0, 0))
			_table[k] = {"tex": load(DIR + k + ".png"), "front": load(DIR + k + "_front.png"), "low": ImageTexture.create_from_image(low),
				"anchor": Vector2(d[k].anchor[0], d[k].anchor[1]), "size": Vector2(d[k].size[0], d[k].size[1])}
	return _table.get(key, {})


func setup(env: EnvironmentField, water: TownWater = null, crowd: Crowd = null) -> RiverLife:
	name = "RiverLife"
	y_sort_enabled = true
	_water = water
	_layer = Town.DecorLayer.new()
	_layer.lights = env.lights
	add_child(_layer)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = SEED
	_night = TownLook.active == Town.Look.NIGHT
	_lane = WATERS.get(City.current().id(), {})
	if _lane.is_empty():
		return self
	for s in env.structures():
		if s.kind == Structure.Kind.BRIDGE and s.role != &"dock" and s.footprint.position.y < _lane.y and s.footprint.end.y > _lane.y:
			_spans.append(Vector2(s.footprint.position.x, s.footprint.end.x))
			_bridges.append(s)
	_moored = City.current().boats()
	for r: Rect2 in _lane.ducks:
		_family(r)
	if not _night:
		if _lane.fisher != Vector2.INF:
			_launch("fisher", 0, _lane.fisher)
		# Under way from the first look on, not all at the river's ends.
		_convoy(1 if _rng.randf() < 0.5 else -1, _rng.randf_range(0.25, 0.6))
	if is_instance_valid(crowd):
		crowd.danger_landed.connect(_on_danger)
	return self


# -- the boats --

## The lane's middle at `x`: straight, but for a bend round each boat that lies moored too near it.
func lane_y(x: float) -> float:
	var out := 0.0
	for m in _moored:
		var gap := float(_lane.y) - m.y
		if absf(gap) < CLEAR and absf(x - m.x) < BEND * 1.6:
			var turn := cos(clampf(absf(x - m.x) / (BEND * 1.6), 0.0, 1.0) * PI) * 0.5 + 0.5
			var by := (CLEAR - absf(gap)) * minf(turn * 1.5, 1.0) * (1.0 if gap >= 0.0 else -1.0)
			out = by if absf(by) > absf(out) else out
	return float(_lane.y) + out


func _launch(kind: String, way: int, at: Vector2) -> Boat:
	var b := Boat.new()
	b.kind = kind
	b.way = way
	b.at = at
	b.crew = ROWERS[_rng.randi() % ROWERS.size()]
	b.t = _rng.randf() * 5.0
	_layer.add_child(b)
	boats.append(b)
	_mirror(b)
	_show(b)
	return b


## Two or three boats one behind another, the first `share` of the way along.
func _convoy(way: int, share := 0.0) -> void:
	var ends: Vector2 = _lane.x
	var head := lerpf(ends.x, ends.y, share) if way > 0 else lerpf(ends.y, ends.x, share)
	var many := _rng.randi_range(2, 3)
	for i in many:
		var kind: String = LOADS[_rng.randi() % LOADS.size()] if _rng.randf() < 0.5 else "skiff"
		_launch(kind, way, Vector2(head - way * i * APART, lane_y(head - way * i * APART)))


func _process(delta: float) -> void:
	if HouseLife.moving:
		step(minf(delta, 0.1))


func step(dt: float) -> void:
	if _lane.is_empty():
		return
	_afraid = maxf(0.0, _afraid - dt)
	var under_way := 0
	for b: Boat in boats.duplicate():
		_step_boat(b, dt)
		if is_instance_valid(b) and not b.is_queued_for_deletion() and b.way != 0:
			under_way += 1
	if under_way == 0 and not _night and _afraid <= 0.0 and _fallen().is_empty():
		_next -= dt
		if _next <= 0.0:
			_next = _rng.randf_range(BETWEEN.x, BETWEEN.y)
			_convoy(1 if _rng.randf() < 0.5 else -1)
	for d in ducks:
		_step_duck(d, dt)


func _step_boat(b: Boat, dt: float) -> void:
	b.t += dt
	if b.sunk >= 0.0:
		b.sunk += dt
		if b.sunk >= SINKING:
			_remove(b)
			return
	elif b.way != 0:
		for s in _fallen():
			if b.at.x > s.x - 0.4 and b.at.x < s.y + 0.4:
				b.sunk = 0.0
				b.queue_redraw()
				return
			var ahead := (s.x - b.at.x) if b.way > 0 else (b.at.x - s.y)
			if ahead > 0.0 and ahead < 2.2:
				_turn(b)
		var pace: float = PACE["barge" if b.poled() else b.kind] * (HURRY if b.fear else 1.0)
		var beat := fposmod(b.t / (PUSH if b.poled() else STROKE), 1.0)
		# The boat gathers way with the pull and glides after it.
		b.at.x += b.way * pace * dt * (1.18 if beat < PULL else 0.78)
		b.at.y = lane_y(b.at.x)
		var ends: Vector2 = _lane.x
		if (b.at.x > ends.y + 0.1) if b.way > 0 else (b.at.x < ends.x - 0.1):
			_remove(b)
			return
	_show(b)


## The stretches of the river under the bridges that have fallen into it.
func _fallen() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in _bridges.size():
		if is_instance_valid(_bridges[i]) and _bridges[i].destroyed:
			out.append(_spans[i])
	return out


static func _key(b: Boat) -> String:
	return b.kind + ("_up" if b.way < 0 else "_down")


func _turn(b: Boat) -> void:
	b.way = -b.way
	_mirror(b)
	b.queue_redraw()


## The boat's image in the water, a new one for the way it goes now.
func _mirror(b: Boat) -> void:
	if is_instance_valid(b.under):
		_images.erase(b.under)
		b.under.queue_free()
	if is_instance_valid(_water) and not art(_key(b)).is_empty():
		b.under = _water.afloat(art(_key(b)))
		_images.append(b.under)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for n in _images:
			if is_instance_valid(n):
				n.queue_free()


func _show(b: Boat) -> void:
	var p := Iso.ground_to_screen(b.at)
	var half: float = 1.5 if b.poled() else 0.9
	b.z_index = 0
	for s in _spans:
		# Until its stern is out on the lower side the bridge lies over it.
		if b.at.x > s.x - 5.0 and b.at.x < s.y + half:
			b.z_index = BENEATH
	var bob := sin(b.t * 1.7) * 0.6
	var a := 1.0
	if b.way != 0:
		var ends: Vector2 = _lane.x
		a = clampf(minf(b.at.x - ends.x, ends.y - b.at.x) / FADE, 0.0, 1.0)
	if b.sunk >= 0.0:
		bob = 0.0
		b.queue_redraw()  # the water rises on it every frame
	b.position = p + Vector2(0, bob)
	b.modulate.a = a
	if is_instance_valid(b.under):
		b.under.position = p
		b.under.modulate.a = a * (1.0 - clampf(b.sunk / (SINKING * 0.5), 0.0, 1.0))
	var beat := PUSH if b.poled() else STROKE
	var now := int(fposmod(b.t * (HURRY if b.fear else 1.0) / beat, 1.0) * STEPS)
	if now != b.step:
		b.step = now
		b.queue_redraw()


func _remove(b: Boat) -> void:
	boats.erase(b)
	if is_instance_valid(b.under):
		_images.erase(b.under)
		b.under.queue_free()
	b.queue_free()


# -- the ducks --

func _family(r: Rect2) -> void:
	var hen: Duck
	for i in 2:
		var d := _duck(1 - i, r, r.position + r.size * Vector2(_rng.randf(), _rng.randf()))
		if i == 0:
			hen = d
	if _night or _rng.randf() < 0.35:
		return
	for i in _rng.randi_range(2, 5):
		var y := _duck(2, r, hen.at)
		y.lead = hen
		y.nth = i + 1


func _duck(sort: int, r: Rect2, at: Vector2) -> Duck:
	var d := Duck.new()
	d.sort = sort
	d.area = r
	d.at = at
	d.goal = at
	d.col = Col.SLEEP if _night else Col.SWIM
	d.left = _rng.randf_range(0.5, 5.0)
	d.t = _rng.randf() * 6.0
	d.flip = _rng.randf() < 0.5
	_layer.add_child(d)
	ducks.append(d)
	_show_duck(d)
	return d


func _step_duck(d: Duck, dt: float) -> void:
	d.t += dt
	d.fear = maxf(0.0, d.fear - dt)
	var pace := 0.32
	if d.fear > 0.0:
		pace = 2.0
		d.col = Col.UP if fmod(d.t * 7.0, 2.0) < 1.0 else Col.DOWN
	elif _night:
		return
	elif d.lead != null:
		# The ducklings swim in a row behind the hen, and stop where she stops.
		var back := 1.0 if d.lead.flip else -1.0
		d.goal = d.lead.at + Vector2(back, -back) * (0.13 + 0.12 * d.nth)
		pace = 0.42
		d.col = Col.SWIM
	else:
		d.left -= dt
		if d.left <= 0.0:
			if d.at.distance_squared_to(d.goal) > 0.01:
				d.left = 0.5
			elif d.col == Col.SWIM and _rng.randf() < 0.62:
				d.col = [Col.LOOK, Col.DIP, Col.TAIL, Col.PREEN][_rng.randi() % 4]
				d.left = _rng.randf_range(1.2, 3.4)
			else:
				d.col = Col.SWIM
				d.goal = d.area.position + d.area.size * Vector2(_rng.randf(), _rng.randf())
				d.left = _rng.randf_range(1.0, 4.0)
	var to := d.goal - d.at
	if to.length_squared() > 0.0004:
		var go := to.limit_length(pace * dt)
		d.at += go
		var x := go.x - go.y
		if absf(x) > 0.0005:
			d.flip = x < 0.0
	_show_duck(d)


func _show_duck(d: Duck) -> void:
	d.position = Iso.ground_to_screen(d.at) + Vector2(0, sin(d.t * 2.3) * 0.4)
	var moving := d.at.distance_squared_to(d.goal) > 0.01
	var now := d.col * 4 + int(d.flip) * 2 + int(moving)
	if now != d.sig:
		d.sig = now
		d.queue_redraw()


# -- the dangers --

func _on_danger(_key: String, points: Array, radius: float) -> void:
	for g: Vector2 in points:
		for b in boats:
			var far := b.at.distance_to(g)
			if b.sunk >= 0.0 or far > radius + FRIGHT:
				continue
			_afraid = 40.0
			if far < radius * SINK_SHARE:
				b.sunk = 0.0
				b.queue_redraw()
			elif b.way != 0:
				b.fear = true
				# Away from it, back the way it came if need be.
				if signf(g.x - b.at.x) == float(b.way):
					_turn(b)
		for d in ducks:
			if d.at.distance_to(g) < radius + FRIGHT:
				d.fear = _rng.randf_range(1.4, 2.6)
				var away := (d.at - g).normalized() if d.at != g else Vector2.RIGHT
				d.goal = (d.at + away * 3.0).clamp(d.area.position, d.area.end)


# -- what is drawn --

## One going down: its bow first, column by column under the water that rises on it, foam along the line, then a few planks left afloat.
static func sinking(b: Boat, hull: Dictionary, top: Vector2) -> void:
	var k := clampf(b.sunk / (SINKING * 0.62), 0.0, 1.0)
	var wide := int((hull.size as Vector2).x)
	var img: Image = (hull.low as ImageTexture).get_image()
	var bow := -1.0 if b.way < 0 else 1.0
	var beat := int(b.sunk * 9.0)
	for x in wide:
		var low := img.get_pixel(x, 0).r * 255.0
		var along := (float(x) / float(wide) - 0.5) * 2.0 * bow
		var down := roundf(DEPTH * k * k * (1.0 + TILT * along) + 5.0 * k)
		# The stern last, and all of it under before the foam closes.
		down = maxf(down, 0.0) + roundf(44.0 * pow(clampf((k - 0.55) / 0.45, 0.0, 1.0), 2.0))
		var tall := low + 1.0 - down
		if tall >= 1.0:
			b.draw_texture_rect_region(hull.tex, Rect2(top + Vector2(x, down), Vector2(1, tall)), Rect2(x, 0, 1, tall))
			if (x * 7 + beat * 5) % 11 < 6:
				b.draw_rect(Rect2(top + Vector2(x, low), Vector2(1, 1)), Color(0.90, 0.96, 0.97, 0.75))
	# The splash of the blow, a ring that opens.
	var ring := b.sunk / 0.7
	if ring < 1.0:
		for i in 26:
			var turn := TAU * i / 26.0
			var r := 12.0 + 24.0 * ring
			if (i * 5 + beat) % 4 != 0:
				b.draw_rect(Rect2((Vector2(cos(turn) * r, sin(turn) * r * 0.5)).round(), Vector2(2, 1)), Color(0.92, 0.97, 0.98, 0.85 * (1.0 - ring)))
			if i % 3 == 0:
				var up := 22.0 * sin(PI * ring) * (0.5 + 0.5 * absf(sin(i * 12.9)))
				b.draw_rect(Rect2((Vector2(cos(turn) * r * 0.6, sin(turn) * r * 0.3 - up)).round(), Vector2(1, 2)), Color(0.88, 0.95, 0.97, 0.9 * (1.0 - ring)))
	# Planks that come up once it is under, and drift.
	var left := (b.sunk - SINKING * 0.40) / (SINKING * 0.60)
	if left > 0.0:
		var fade := clampf((1.0 - left) * 2.5, 0.0, 1.0)
		for i in 5:
			var at := Vector2(-20 + i * 10 + sin(b.sunk * 1.3 + i) * 1.5, -7 + (i * 7) % 11 + i * 2 + sin(b.sunk * 2.1 + i * 2.0)).round()
			var lie := Vector2(5 + i % 3, 1) if i % 2 == 0 else Vector2(3, 2)
			b.draw_rect(Rect2(at + Vector2(-1, lie.y), Vector2(lie.x + 2, 1)), Color(0.88, 0.95, 0.96, 0.45 * fade))
			b.draw_rect(Rect2(at, lie), Color(PALE if i % 2 == 0 else WOOD, fade))

static func _px(s: float, y: float, z: float) -> Vector2:
	return Vector2((s - y) * 32.0, (s + y) * 16.0 - z)


## One in a boat, their legs behind the thwart.
static func seated(c: CanvasItem, design: String, anim: int, facing: int, f: int, at := Vector2.ZERO) -> void:
	if not (PeopleArt.ready() and PeopleArt.has(design)):
		return
	var info := PeopleArt.info(design)
	var row := anim * 4 + facing
	var cell: Vector2 = info[3]
	var to := PeopleArt.dst(info, at)
	var feet := (at.y - to.position.y) / to.size.y * cell.y
	var keep := clampf(feet - SEATED, 1.0, cell.y)
	c.draw_texture_rect_region(info[6], Rect2(to.position, Vector2(to.size.x, to.size.y * keep / cell.y)),
		Rect2(info[0] + Vector2((f % maxi(1, info[4][row])) * cell.x, info[9][row] * cell.y), Vector2(cell.x, keep)))


## The oar of side `side` (1: the near one), `share` of the way through its stroke: straight from the hands over the rail's lock.
static func oar(c: CanvasItem, way: int, side: float, share: float) -> void:
	var reach := 0.0
	var lift := 0.0
	if share < PULL:
		reach = -0.34 + 0.68 * share / PULL
	else:
		var q := (share - PULL) / (1.0 - PULL)
		reach = 0.34 - 0.68 * q
		lift = 5.0 * sin(q * PI)
	var lock := Vector3(0.02 * way, side * 0.25, 8.0)
	var hand := Vector3(lock.x + reach * 0.42 * way, side * 0.07, 10.5 - lift * 0.35)
	var neck := lock + (lock - hand) * 1.81
	var tip := lock + (lock - hand) * 2.45
	neck.z = maxf(neck.z, lift)
	tip.z = maxf(tip.z, lift - 1.0)
	var a := FarFolk._run(_px(hand.x, hand.y, hand.z), _px(neck.x, neck.y, neck.z))
	var b := FarFolk._run(_px(neck.x, neck.y, neck.z), _px(tip.x, tip.y, tip.z))
	FarFolk._stick(c, a, WOOD, true)
	FarFolk._stick(c, b, PALE, true)
	FarFolk._stick(c, a, WOOD, false)
	FarFolk._stick(c, b, PALE, false)


## The bargeman at the stern, who leans on the pole: set down ahead, pushed back, lifted out.
static func pole(c: CanvasItem, design: String, way: int, share: float) -> void:
	var back := share / PULL if share < PULL else 1.0 - (share - PULL) / (1.0 - PULL)
	var lift := 0.0 if share < PULL else 7.0 * sin((share - PULL) / (1.0 - PULL) * PI)
	var at := _px(-1.02 * way, 0.05, 6.0)
	var foot := _px((-0.95 - 0.55 * back) * way, 0.52, lift - 2.0)
	var top := at + Vector2(0, -15.0) + (at + Vector2(0, -15.0) - foot) * 0.45
	var facing := PeopleArt.Facing.SE if way > 0 else PeopleArt.Facing.NW
	seated(c, design, SWING, facing, ROWING[int(share * 8.0) % 8], at + Vector2(0, 3.0))
	var pts := FarFolk._run(top, foot)
	FarFolk._stick(c, pts, WOOD, true)
	FarFolk._stick(c, pts, WOOD, false)


## The fisher at anchor: a rod over the far side, its line and the float that dips now and then.
static func angler(c: CanvasItem, design: String, step: int) -> void:
	seated(c, design, 0, PeopleArt.Facing.NE, 0, Vector2(0, -SIT))
	var tip := Vector2(24, -25)
	var pts := FarFolk._run(Vector2(4, -10), tip)
	FarFolk._stick(c, pts, WOOD, true)
	FarFolk._stick(c, pts, WOOD, false)
	var dip := 1.0 if step in [5, 6, 11] else 0.0
	var cork := Vector2(30, -8 + dip)
	c.draw_line(tip, cork, Color(0.9, 0.92, 0.9, 0.45), 1.0)
	c.draw_rect(Rect2(cork, Vector2(2, 2)), Color("b65a3a"))
	if dip > 0.0:
		c.draw_rect(Rect2(cork + Vector2(-3, 2), Vector2(8, 1)), FOAM)


## The broken lines that spread behind a boat under way.
static func wake(c: CanvasItem, off: Vector2, way: int, wide: bool, step: int) -> void:
	var stern := 1.3 if wide else 0.7
	var half := 0.36 if wide else 0.2
	for i in 7:
		var s := stern + i * 0.17 + float(step % 4) * 0.04
		var col := Color(FOAM, FOAM.a * (1.0 - i / 7.5))
		for side: float in [-1.0, 1.0]:
			if (i + step / 4 + int(side > 0.0)) % 3 == 0:
				continue
			c.draw_rect(Rect2((_px(-s * way, side * (half + i * 0.055), 0.0) + off).round(), Vector2(3, 1)), col)
