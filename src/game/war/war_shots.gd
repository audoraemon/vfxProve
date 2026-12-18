class_name WarShots
extends Node2D
## The War Field's arrows and bolts (Crusade War, CW24): streaks from a shooter to its target, kept in one ring buffer of at most
## CAP and drawn in a single draw_multiline_colors() call a frame. Never a node per shot. Ground points in, screen drawn (Iso).

enum Kind { ARROW, BOLT, STONE }

const CAP := 64
## A streak shows this long; the flight is the first part of it (the head runs from the shooter to the target, the tail follows).
const LIFE := 0.25
const COLOURS := [Color(0.93, 0.88, 0.7), Color(1.0, 0.82, 0.3), Color(0.62, 0.58, 0.54)]
## A catapult's stone (Crusade War 2, spec 6.3): an arc in the same buffer, drawn as a short trail and a small cross at its head: STONE_SEGMENTS segments a stone, no node and no
## draw call more. Its flight is as long as the caller says (add()'s `life`), its top STONE_ARC_PX screen pixels over the straight line at most.
const STONE_SEGMENTS := 3
const STONE_ARC_PX := 70.0
const STONE_TRAIL := 0.14
const STONE_CROSS_PX := 2.5

var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _born := PackedFloat32Array()
var _kind := PackedInt32Array()
var _life := PackedFloat32Array()
## How many screen pixels up a streak starts and ends (a shooter on the wall walk, a target on it): 0 for every ground-level shot.
var _up_from := PackedFloat32Array()
var _up_to := PackedFloat32Array()
var _head := 0
var _count := 0
var _clock := 0.0
## How many times the layer has drawn (a test pins one call a frame).
var draws := 0
## Told where every streak lands (from, to, kind): WarMoments' sparks. Look only.
var landed := Callable()


func _init() -> void:
	_from.resize(CAP)
	_to.resize(CAP)
	_born.resize(CAP)
	_kind.resize(CAP)
	_life.resize(CAP)
	_up_from.resize(CAP)
	_up_to.resize(CAP)


## A streak from `from` to `to` (ground points) of `kind`; the oldest is overwritten past CAP. A STONE flies `life` seconds (an arrow's LIFE otherwise) and
## `landed` is not told of it: the catapult says when it comes down.
## `up_from` and `up_to` raise the two ends on the screen by that many pixels (a figure on the wall walk, CW3-16): 0 at the ground.
func add(from: Vector2, to: Vector2, kind: int = Kind.ARROW, life := 0.0, up_from := 0.0, up_to := 0.0) -> void:
	_from[_head] = from
	_to[_head] = to
	_up_from[_head] = up_from
	_up_to[_head] = up_to
	_born[_head] = _clock
	_kind[_head] = kind
	_life[_head] = life if kind == Kind.STONE and life > 0.0 else LIFE
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)
	if landed.is_valid() and kind != Kind.STONE:
		landed.call(from, to, kind)
	queue_redraw()


## Age every streak; the redraw is asked for only while any is alive.
func step(delta: float) -> void:
	_clock += delta
	if _count > 0:
		queue_redraw()


func _process(delta: float) -> void:
	step(delta)


## How many streaks are alive now.
func live() -> int:
	var n := 0
	for i in _count:
		if _clock - _born[i] < _life[i]:
			n += 1
	return n


## The live streaks as screen segments (two points each), the head of the flight to its tail: what _draw() draws in one call.
func segments() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in _count:
		var age := _clock - _born[i]
		if age >= _life[i]:
			continue
		var a := Iso.ground_to_screen(_from[i]) - Vector2(0.0, _up_from[i])
		var b := Iso.ground_to_screen(_to[i]) - Vector2(0.0, _up_to[i])
		if _kind[i] == Kind.STONE:
			_stone_segments(out, a, b, clampf(age / _life[i], 0.0, 1.0))
			continue
		var head := clampf(age / (LIFE * 0.6), 0.0, 1.0)
		var tail := clampf((age - LIFE * 0.3) / (LIFE * 0.7), 0.0, 1.0)
		out.append(a.lerp(b, tail * head))
		out.append(a.lerp(b, head))
	return out


## A stone's three segments at flight fraction `u`: the trail behind its head and a small cross on it. The arc rises over the straight line by 4u(1-u) of its height.
static func _stone_point(a: Vector2, b: Vector2, u: float) -> Vector2:
	var h := minf(a.distance_to(b) * 0.5, STONE_ARC_PX)
	return a.lerp(b, u) + Vector2(0.0, -h * 4.0 * u * (1.0 - u))


func _stone_segments(out: PackedVector2Array, a: Vector2, b: Vector2, u: float) -> void:
	var head := _stone_point(a, b, u)
	out.append(_stone_point(a, b, maxf(u - STONE_TRAIL, 0.0)))
	out.append(head)
	out.append(head + Vector2(-STONE_CROSS_PX, 0.0))
	out.append(head + Vector2(STONE_CROSS_PX, 0.0))
	out.append(head + Vector2(0.0, -STONE_CROSS_PX))
	out.append(head + Vector2(0.0, STONE_CROSS_PX))


func _colours() -> PackedColorArray:
	var out := PackedColorArray()
	for i in _count:
		var age := _clock - _born[i]
		if age >= _life[i]:
			continue
		var c: Color = COLOURS[clampi(_kind[i], 0, COLOURS.size() - 1)]
		if _kind[i] == Kind.STONE:
			for k in STONE_SEGMENTS:
				out.append(c)
			continue
		c.a = 1.0 - clampf(age / LIFE, 0.0, 1.0) * 0.6
		out.append(c)
	return out


func _draw() -> void:
	var seg := segments()
	if seg.is_empty():
		return
	draws += 1
	draw_multiline_colors(seg, _colours(), 1.0)
