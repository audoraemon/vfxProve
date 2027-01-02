class_name WarFx
extends Node2D
## The War Field's living feedback (polish lane M): the dust plume that telegraphs a wave, the gate's dust burst, a priest ring's chant pulse and the militia's cheer motes (the sparks of blades and arrows:
## WarSparks). Every effect is a slot in ONE ring buffer of at most CAP, drawn in one pass a frame, never a node per effect. Ground points in, screen drawn (Iso). Look only: it reads no game state and
## draws no number from the crowd.

enum Kind { DUST, RING, MOTE }

const CAP := 160
const DUST_COL := Color(0.78, 0.68, 0.52)

var _kind := PackedInt32Array()
var _born := PackedFloat32Array()
var _life := PackedFloat32Array()
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _h := PackedFloat32Array()
var _vh := PackedFloat32Array()
var _col := PackedColorArray()
var _size := PackedFloat32Array()
var _head := 0
var _count := 0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
## How many passes have drawn (a test pins it to one a frame).
var draws := 0


func _init() -> void:
	_rng.seed = 0x5BA7C
	_kind.resize(CAP)
	_born.resize(CAP)
	_life.resize(CAP)
	_pos.resize(CAP)
	_vel.resize(CAP)
	_h.resize(CAP)
	_vh.resize(CAP)
	_col.resize(CAP)
	_size.resize(CAP)
	for i in CAP:
		_life[i] = 0.0
	z_index = 2


func _put(kind: int, at: Vector2, vel: Vector2, h: float, vh: float, life: float, col: Color, size: float, delay := 0.0) -> void:
	_kind[_head] = kind
	_pos[_head] = at
	_vel[_head] = vel
	_h[_head] = h
	_vh[_head] = vh
	_born[_head] = _clock + delay
	_life[_head] = life
	_col[_head] = col
	_size[_head] = size
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)


## The wave's telegraph: a plume of dust rising from `at` and drifting east over `seconds`, one puff about every 0.45 s.
func plume(at: Vector2, seconds: float) -> void:
	var n := maxi(int(seconds / 0.45), 3)
	for i in n:
		var jitter := Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-3.5, 3.5))
		_put(Kind.DUST, at + jitter, Vector2(0.35, 0.0), 4.0, _rng.randf_range(14.0, 24.0), 4.6, Color(DUST_COL, 0.62), _rng.randf_range(8.0, 12.0),
			seconds * float(i) / float(n))


## A burst of dust and splinters where the gate gave way.
func burst(at: Vector2) -> void:
	for i in 14:
		var v := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 1.6)
		_put(Kind.DUST, at + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-2.0, 2.0)), v, _rng.randf_range(2.0, 14.0), _rng.randf_range(8.0, 26.0),
			_rng.randf_range(1.6, 2.8), Color(DUST_COL, 0.7), _rng.randf_range(4.0, 8.0))


## A priest's chant: a ring of light that widens from the ring's middle to its edge (`radius`, ground units) and fades.
func ring(at: Vector2, radius: float, col: Color) -> void:
	_put(Kind.RING, at, Vector2.ZERO, 0.0, 0.0, 1.1, col, radius)


## The militia cheer: motes of the god's light rising off our line.
func cheer(at: Vector2, col: Color, n := 6) -> void:
	for i in n:
		var j := Vector2(_rng.randf_range(-2.5, 2.5), _rng.randf_range(-2.5, 2.5))
		_put(Kind.MOTE, at + j, Vector2.ZERO, _rng.randf_range(4.0, 10.0), _rng.randf_range(24.0, 44.0), _rng.randf_range(0.7, 1.2), col, 2.0,
			_rng.randf_range(0.0, 0.25))


## How many effects are alive now.
func live() -> int:
	var n := 0
	for i in _count:
		if _clock - _born[i] < _life[i] and _clock >= _born[i]:
			n += 1
	return n


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	if _count > 0:
		queue_redraw()


func _draw() -> void:
	if _count == 0:
		return
	draws += 1
	for i in _count:
		var age := _clock - _born[i]
		if age < 0.0 or age >= _life[i]:
			continue
		var k := age / _life[i]
		var g := _pos[i] + _vel[i] * age
		var h := _h[i] + _vh[i] * age
		var screen := Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0 - h)
		var col := _col[i]
		match _kind[i]:
			Kind.DUST:
				var c := col
				c.a = col.a * sin(clampf(k, 0.0, 1.0) * PI) * 0.9
				draw_circle(screen, _size[i] * (0.6 + k * 1.1), c)
			Kind.RING:
				var radius := _size[i] * (0.3 + 0.7 * k)
				var c := col
				c.a = col.a * (1.0 - k)
				var centre := Iso.ground_to_screen(_pos[i])
				draw_set_transform(centre, 0.0, Vector2(1.0, 0.5))
				draw_arc(Vector2.ZERO, radius * 32.0 * 1.41, 0.0, TAU, 28, c, 1.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			Kind.MOTE:
				var c := col
				c.a = 1.0 - k
				draw_rect(Rect2(screen - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), c)
