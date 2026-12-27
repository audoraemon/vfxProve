class_name SolarisPit
extends Node2D
## The hole the Light of Solaris leaves: a pit of the beam's radius, burned straight down, that stays for the rest of
## the mission (in the Cube's higher chambers only `life` seconds: MissionDirector.seal_life()). The ground round it stays walkable and nobody knows to avoid it: whoever steps in falls and is gone
## (damage kind `pit`). It glows molten at first and cools to bare rock. It is drawn in the world layer, sorted at its
## far rim (under the iso basis, so its circle projects to the ground's ellipse): whatever stands behind it is under
## it, and whoever stands in front of it -- or is falling into it -- is drawn over it. The rubble of what stood over
## it is hidden (LightOfSolaris._lift()). Battlefield.clear_effects() frees it by its group.

## What an effect leaves behind for good.
const GROUP := &"fx_lasting"
## Rubble that stays even over the hole: a gate or the bridge may yet be rebuilt.
const KEEP_RUBBLE := [&"gate", &"bridge"]
const SHADER := preload("res://shaders/solaris_pit.gdshader")
## The hole's share of the drawn quad; the rest is the scorched apron (the shader's `hole`).
const HOLE_SHARE := 0.74
## Someone falls once this far inside the rim: a step past the lip, not a toe on it.
const FALL_SHARE := 0.9
## How often it looks for someone to take.
const CHECK_EVERY := 0.1
## Seconds the opening takes; and, once the beam has lifted (armed), the rock stays molten and then takes to cool.
const OPEN := 0.4
const HOT := 0.8
const COOL := 7.0
## A pit with a `life`: its picture goes out over this long, and its ground is whole again.
const CLOSE := 1.5

var center := Vector2.ZERO
var radius := 1.0
## Off while the beam still stands on it: the beam takes them first.
var armed := false
## How many have fallen in.
var fallen := 0
## Seconds the pit stays open (INF: the rest of the mission), and whether it has closed: it takes nobody then.
var life := INF
var closed := false
## Crusade War 4 (B3): Callable(g: Vector2) -> bool, set by the War Field's hazard registry while a bridge stands over the pit: whoever stands on the bridge is not taken. Invalid (the default): no bridge.
var bridged := Callable()

## A number of its own for the War Field's hazard registry (hazard_area()): one more for every pit made.
static var _made := 0
var _hazard_id := 0
var _field: EnemyField
var _quad: QuadFx
var _age := 0.0
## Seconds since the beam lifted.
var _open_air := 0.0
var _check_in := 0.0
## The rubble hide_rubble() hid, shown again when the pit closes.
var _hidden: Array[Structure] = []
var _env: EnvironmentField
var _rng := RandomNumberGenerator.new()


func setup(field: EnemyField, at: Vector2, r: float, seed_value: float) -> SolarisPit:
	_field = field
	center = at
	radius = r
	_made += 1
	_hazard_id = 1000000 + _made
	add_to_group(GROUP)
	_rng.seed = int(seed_value * 1000.0)
	# Sorted by its far rim: the node sits there, and the quad hangs the hole's radius below it (screen-down is the
	# ground's (1, 1) way).
	var far_rim := r * FxParts.PX_PER_UNIT_MINOR
	transform = Transform2D(Iso.BASIS.x, Iso.BASIS.y, Iso.ground_to_screen(at) - Vector2(0, far_rim))
	# The shader keeps its own time; this node drives the opening and the cooling.
	_quad = QuadFx.new().setup(SHADER, Vector2.ONE * r * 2.0 / HOLE_SHARE).run_on_shader_clock()
	_quad.set_param("hole", HOLE_SHARE)
	_quad.set_param("seed", seed_value)
	_quad.set_param("open", 0.0)
	_quad.set_param("heat", 1.0)
	_quad.position = Vector2.ONE * (far_rim / 32.0)
	add_child(_quad)
	return self


## The Wandering Sun carries the pit with the pillar: its centre and its quad move, nothing else changes.
func move_to(g: Vector2) -> void:
	center = g
	var far_rim := radius * FxParts.PX_PER_UNIT_MINOR
	transform = Transform2D(Iso.BASIS.x, Iso.BASIS.y, Iso.ground_to_screen(g) - Vector2(0, far_rim))


func _process(delta: float) -> void:
	advance(delta)


## Drive it by hand (tests) or from _process.
func advance(delta: float) -> void:
	_age += delta
	if _age >= life:
		_close()
		return
	if armed:
		_open_air += delta
	if _open_air <= HOT + COOL + CHECK_EVERY:
		_quad.set_param("open", clampf(_age / OPEN, 0.0, 1.0))
		_quad.set_param("heat", clampf(1.0 - (_open_air - HOT) / COOL, 0.0, 1.0))
	_check_in -= delta
	if armed and _check_in <= 0.0:
		_check_in = CHECK_EVERY
		swallow()


## The pit's time is up: it takes nobody, its picture goes out, and the ground is whole (its rubble shown again) when it is gone.
func _close() -> void:
	if not closed:
		closed = true
		armed = false
		if _env != null and _env.structure_destroyed.is_connected(_on_structure_destroyed):
			_env.structure_destroyed.disconnect(_on_structure_destroyed)
	var left := 1.0 - clampf((_age - life) / CLOSE, 0.0, 1.0)
	_quad.set_param("alpha", left)
	if left <= 0.0 and not is_queued_for_deletion():
		for v: Variant in _hidden:  # untyped: one may have been freed while the pit stood open
			if is_instance_valid(v):
				(v as Structure).visible = true
		_hidden.clear()
		queue_free()


## The rubble of whatever stood over the hole -- the Citadel's parts too -- is hidden, now and whenever something
## else comes down over it later.
func hide_rubble(env: EnvironmentField) -> void:
	if closed:
		return
	_env = env
	for s in env.structures():
		if is_instance_valid(s) and s.destroyed:
			_on_structure_destroyed(s, &"")
	if not env.structure_destroyed.is_connected(_on_structure_destroyed):
		env.structure_destroyed.connect(_on_structure_destroyed)


func _on_structure_destroyed(s: Structure, _kind: StringName) -> void:
	if is_instance_valid(s) and not KEEP_RUBBLE.has(s.role) and s.distance_to(center) <= radius:
		s.visible = false
		_hidden.append(s)


## What the War Field's hazard registry reads (WarHazards): the hole as a circle, once it is armed. A pure read; {} before.
func hazard_area() -> Dictionary:
	if not armed:
		return {}
	return {"id": _hazard_id, "kind": &"pit", "shape": &"circle", "at": center, "r": radius * FALL_SHARE,
		"a": center, "b": center, "half": 0.0}


## Whether `g` is over the hole.
func over(g: Vector2) -> bool:
	return g.distance_to(center) <= radius * FALL_SHARE


## Everyone standing over the hole falls; returns how many did.
func swallow() -> int:
	if closed or not is_instance_valid(_field):
		return 0
	var took := 0
	if not _field.rank_hosts.is_empty():
		_field.wake_falling(center, radius * FALL_SHARE, func(g: Vector2) -> bool: return not (bridged.is_valid() and bool(bridged.call(g))))
	for e in _field.fighters_in_radius(center, radius * FALL_SHARE):
		var p := e as Person
		if p != null and p.inside:
			continue
		var at := e.ground_pos
		if bridged.is_valid() and bool(bridged.call(at)):
			continue
		if _field.kill(e, &"pit", center):
			took += 1
			_crumble(at)
	fallen += took
	return took


## The lip gives way under someone: a puff of dust where they stood and a few chips of rock tumbling in after them.
## Put beside the pit in the world layer, so it sorts over the hole like the one falling.
func _crumble(at: Vector2) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dust := PixelParticles.new()
	dust.rng.seed = _rng.randi()
	dust.shape = PixelParticles.Shape.PUFF
	dust.ramp = PackedColorArray(FxParts.DUST_LIFE)
	dust.position = Iso.ground_to_screen(at) + Vector2(0, -1)  # a pixel up: it sorts behind the one falling
	dust.drag = 1.6
	dust.gravity = -6.0
	parent.add_child(dust)
	dust.burst(6, {"radius": 7.0, "speed": Vector2(8, 24), "dir": PixelParticles.Dir.OUTWARD, "alt": Vector2(0, 3),
		"alt_speed": Vector2(3, 12), "life": Vector2(0.3, 0.6), "size": Vector2(1, 3), "size_end_mul": 1.5})
	var chips := PixelParticles.new()
	chips.rng.seed = _rng.randi()
	chips.shape = PixelParticles.Shape.CHUNK
	chips.ramp = PackedColorArray(FxParts.ROCK)
	chips.position = Iso.ground_to_screen(at) + Vector2(0, -1)
	chips.gravity = -520.0  # into the hole: the chips drop and keep dropping, with no ground to land on
	parent.add_child(chips)
	chips.burst(6, {"radius": 6.0, "speed": Vector2(4, 14), "dir": PixelParticles.Dir.INWARD, "alt": Vector2(0, 3),
		"alt_speed": Vector2(-10, 20), "life": Vector2(0.4, 0.7), "size": Vector2(1, 2)})
