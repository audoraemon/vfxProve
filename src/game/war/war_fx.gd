class_name WarFx
extends Node2D
const BPX164 := preload("res://src/core/bench_prof.gd")
## The War Field's living feedback (polish lane M): blade sparks and arrow-landing sparks that fly in arcs with shadows on the ground, the dust plume that
## telegraphs a wave, the gate's dust burst, a priest ring's chant pulse and the militia's cheer motes. Every effect is a slot in ONE ring buffer of at
## most CAP, drawn in one pass a frame (a few multiline and circle calls, never a node per effect); a frame accepts at most FRAME_BUDGET new sparks, so a
## melee of two hundred cannot flood it. Ground points in, screen drawn (Iso). Look only: it reads no game state and draws no number from the crowd.

enum Kind { SPARK, DUST, RING, MOTE }

const CAP := 160
## Most sparks one frame may start.
const FRAME_BUDGET := 6
const GRAVITY := 340.0
const SPARK_COL := Color(1.0, 0.86, 0.5)
const SPARK_HOT := Color(1.0, 0.97, 0.85)
const SHADOW_COL := Color(0.0, 0.0, 0.0, 0.45)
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
var _budget := FRAME_BUDGET
var _rng := RandomNumberGenerator.new()
## How many passes have drawn (a test pins it to one a frame), and how many sparks were refused by the budget.
var draws := 0
var refused := 0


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


## A clash of blades at `at` (ground): a handful of sparks thrown up in arcs, each with its shadow on the ground.
func clash(at: Vector2, delay := 0.0) -> void:
	for i in 3:
		if _budget <= 0:
			refused += 1
			return
		_budget -= 1
		var a := _rng.randf() * TAU
		var v := Vector2.from_angle(a) * _rng.randf_range(0.8, 2.0)
		_put(Kind.SPARK, at, v, _rng.randf_range(8.0, 13.0), _rng.randf_range(55.0, 110.0), _rng.randf_range(0.26, 0.42),
			SPARK_HOT if i == 0 else SPARK_COL, 1.0, delay)


## An arrow or bolt landing at `to` after its flight: two sparks and a small puff.
func arrow_hit(to: Vector2, bolt := false) -> void:
	var delay := 0.12
	for i in 2:
		if _budget <= 0:
			refused += 1
			return
		_budget -= 1
		var v := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.4, 1.1)
		_put(Kind.SPARK, to, v, _rng.randf_range(4.0, 8.0), _rng.randf_range(35.0, 70.0), _rng.randf_range(0.2, 0.32),
			Color(1.0, 0.82, 0.3) if bolt else SPARK_COL, 1.0, delay)
	_put(Kind.DUST, to, Vector2(0.0, 0.0), 2.0, 6.0, 0.5, Color(DUST_COL, 0.35), 2.0, delay)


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
	var t__ := BPX164.begin()
	_process__raw(delta)
	BPX164.add(&"p:war_fx", t__)


func _process__raw(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	_clock += delta
	_budget = FRAME_BUDGET
	if _count > 0:
		queue_redraw()


## One effect's state at the frame's clock: {"screen": Vector2 (the effect itself), "shadow": Vector2 (its ground point), "k": 0..1 of its life, "h": px}.
func _state(i: int) -> Dictionary:
	var age := _clock - _born[i]
	var k := age / _life[i]
	var g := _pos[i] + _vel[i] * age
	var h := _h[i] + _vh[i] * age
	if _kind[i] == Kind.SPARK:
		h = _h[i] + _vh[i] * age - 0.5 * GRAVITY * age * age
		h = maxf(h, 0.0)
	return {"screen": Iso.ground_to_screen(g) - Vector2(0.0, h), "shadow": Iso.ground_to_screen(g), "k": k, "h": h, "g": g}


func _draw() -> void:
	var t__ := BPX164.begin()
	_draw__raw()
	BPX164.add(&"d:war_fx", t__)
	BPX164.count(&"nd:war_fx")


func _draw__raw() -> void:
	if _count == 0:
		return
	draws += 1
	var spark_seg := PackedVector2Array()
	var spark_col := PackedColorArray()
	var shadow_seg := PackedVector2Array()
	for i in _count:
		var age := _clock - _born[i]
		if age < 0.0 or age >= _life[i]:
			continue
		# (_state(i), written out: no dictionary for every spark of every frame)
		var k := age / _life[i]
		var g := _pos[i] + _vel[i] * age
		var h := _h[i] + _vh[i] * age
		if _kind[i] == Kind.SPARK:
			h = maxf(h - 0.5 * GRAVITY * age * age, 0.0)
		var shadow := Vector2((g.x - g.y) * 32.0, (g.x + g.y) * 16.0)
		var screen := shadow - Vector2(0.0, h)
		var col := _col[i]
		match _kind[i]:
			Kind.SPARK:
				var prev := _state_at(i, maxf(age - 0.05, 0.0))
				spark_seg.append(prev)
				spark_seg.append(screen)
				var c := col
				c.a = 1.0 - k * k
				spark_col.append(c)
				shadow_seg.append(shadow - Vector2(1.0, 0.0))
				shadow_seg.append(shadow + Vector2(1.0, 0.0))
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
	if not shadow_seg.is_empty():
		draw_multiline(shadow_seg, SHADOW_COL, 1.0)
	if not spark_seg.is_empty():
		draw_multiline_colors(spark_seg, spark_col, 1.0)


## Where effect `i` stood `age` seconds into its life (screen), for a spark's tail.
func _state_at(i: int, age: float) -> Vector2:
	var g := _pos[i] + _vel[i] * age
	var h := maxf(_h[i] + _vh[i] * age - 0.5 * GRAVITY * age * age, 0.0)
	return Iso.ground_to_screen(g) - Vector2(0.0, h)
