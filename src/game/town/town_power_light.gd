class_name TownPowerLight
extends Node
## The light of powers on the walls they face (DAY and NIGHT): every light a power or a fire casts (LightField's moving ones, never the
## torches) falls on the buildings round it pixel by pixel, by how near and how much turned to it each stone is
## (structure_sprite.gdshader, power_light()). A building in flames lights itself, its neighbours and, at NIGHT, the ground. A few uniforms on the buildings in reach, each frame, while something burns; nothing
## otherwise. Drawing only.

## The strongest lights a building takes.
const MOST := 4
## A light reaches this much further up a wall than its glow on the ground.
const REACH := 1.7
## How high it burns (ground units).
const HIGH := 0.7
## A light fainter than this counts for nothing.
const FAINT := 0.04
## How far outside the view a light still counts (screen px).
const PAST_VIEW := 260.0
## A building in flames: its light's radius (ground units), strength and colour, how long it takes to grow or die (seconds), its glow on
## the ground (px, strength), and how often burning buildings are looked for.
const FIRE_RADIUS := 2.4
const FIRE_POWER := 1.1
const FIRE := Color(1.0, 0.56, 0.2)
const FIRE_EASE := 0.6
const FIRE_GLOW := 110.0
const FIRE_GLOW_ALPHA := 0.8
const FIRE_LOOK := 0.1
## Its flicker steps this often, as pixel art does (seconds).
const FIRE_STEP := 1.0 / 15.0

## Buildings lit now, by instance id (for tests too).
var lit := {}
## Buildings in flames, by instance id: {"s", "heat" 0 to 1}.
var fires := {}
var _env: EnvironmentField
var _pools: TownPools
var _time := 0.0
var _look_in := 0.0
var _fire_for := 0.0
## Whether a power's light burned at the last step.
var _was_moving := false


func setup(town: Town) -> TownPowerLight:
	name = "PowerLight"
	_env = town._env
	for n in town.look_nodes():
		if n is TownPools:
			_pools = n
	process_priority = 100  # after the effects have moved their lights
	return self


func _process(delta: float) -> void:
	step(delta)


func step(delta := 0.0) -> void:
	_time += delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = FIRE_LOOK
		_find_fires()
	_fire_for += delta
	var flick := _fire_for >= FIRE_STEP and not fires.is_empty()
	if flick:
		_flicker(_fire_for)
	if _fire_for >= FIRE_STEP:
		_fire_for = 0.0
	var moving: Array = []
	if _env != null and is_instance_valid(_env.lights):
		moving = _env.lights._lights.filter(func(l): return not l.get("static", false) and float(l.intensity) > FAINT)
	if not flick and moving.is_empty() and not _was_moving:
		return
	_was_moving = not moving.is_empty()
	var now := {}
	for l: Dictionary in moving:
		_reach(l, now)
	for f: Dictionary in fires.values():
		if f.has("light"):
			_reach(f.light, now)
	for id: int in now:
		var e: Array = now[id]
		var near: Array = e[1]
		near.sort_custom(func(a, b): return a[0] > b[0])
		_light(e[0], near.slice(0, MOST))
	for id: int in lit:
		if not now.has(id):
			var s := instance_from_id(id) as Structure
			if s != null:
				_light(s, [])
	lit = now


func _find_fires() -> void:
	if _env == null:
		return
	for s in _env._structures:
		if s.aflame() and not fires.has(s.get_instance_id()):
			fires[s.get_instance_id()] = {"s": s, "heat": 0.0}


## The light of every building in flames, `dt` seconds on: it grows and dies softly and flickers.
func _flicker(dt: float) -> void:
	var glow: Array = []
	for id: int in fires.keys():
		var f: Dictionary = fires[id]
		if not is_instance_valid(f.s):
			fires.erase(id)
			continue
		var s: Structure = f.s
		var burns := s.aflame()
		f.heat = move_toward(f.heat, 1.0 if burns else 0.0, dt / FIRE_EASE)
		if f.heat <= 0.0 and not burns:
			fires.erase(id)
			continue
		var phase := float(id % 97)
		var level: float = f.heat * (0.86 + 0.09 * sin(_time * 9.0 + phase) + 0.05 * sin(_time * 23.0 + phase * 1.7))
		# In front of its front corner, where the flames are drawn, so its own walls glow too.
		f["light"] = {"pos": s.footprint.end + Vector2(0.45, 0.45), "radius": FIRE_RADIUS, "intensity": FIRE_POWER * level, "color": FIRE,
			"high": HIGH if s.destroyed else maxf(HIGH, s.height * 0.45 / TownRelief.TALL)}
		glow.append([Iso.ground_to_screen(s.footprint.end), FIRE_GLOW, Color(FIRE, FIRE_GLOW_ALPHA * level)])
	if is_instance_valid(_pools):
		_pools.set_fires(glow)


## Adds light `l` to every building it reaches: now[instance id] = [building, [[strength, light], ...]].
func _reach(l: Dictionary, now: Dictionary) -> void:
	var g: Vector2 = l.pos
	if Structure.view.has_area() and not Structure.view.grow(PAST_VIEW).has_point(Iso.ground_to_screen(g)):
		return
	var r: float = l.radius * REACH
	for s in _env.near(g, r):
		if s.sprite.is_empty():
			continue
		var d := g.distance_to(g.clamp(s.footprint.position, s.footprint.end)) / r
		var strength: float = l.intensity * pow(maxf(1.0 - d * d, 0.0), 2.0)
		if strength <= FAINT:
			continue
		var id := s.get_instance_id()
		if not now.has(id):
			now[id] = [s, []]
		now[id][1].append([strength, l])


func _light(s: Structure, near: Array) -> void:
	var at := PackedVector4Array()
	var col := PackedVector4Array()
	for n: Array in near:
		var l: Dictionary = n[1]
		var g: Vector2 = l.pos - s.footprint.end
		var c: Color = l.color
		at.append(Vector4(g.x, g.y, l.get("high", HIGH), l.radius * REACH))
		col.append(Vector4(c.r, c.g, c.b, l.intensity))
	at.resize(MOST)
	col.resize(MOST)
	for v in s.sprite_views():
		v.set_power(near.size(), at, col, s.footprint.size)
