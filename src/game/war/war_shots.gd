class_name WarShots
extends Node2D
## The War Field's arrows and bolts (Crusade War, CW24): streaks from a shooter to its target, kept in one ring buffer of at most
## CAP and drawn in a single draw_multiline_colors() call a frame. Never a node per shot. Ground points in, screen drawn (Iso).

enum Kind { ARROW, BOLT }

const CAP := 64
## A streak shows this long; the flight is the first part of it (the head runs from the shooter to the target, the tail follows).
const LIFE := 0.25
const COLOURS := [Color(0.93, 0.88, 0.7), Color(1.0, 0.82, 0.3)]

var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _born := PackedFloat32Array()
var _kind := PackedInt32Array()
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


## A streak from `from` to `to` (ground points) of `kind`; the oldest is overwritten past CAP.
func add(from: Vector2, to: Vector2, kind: int = Kind.ARROW) -> void:
	_from[_head] = from
	_to[_head] = to
	_born[_head] = _clock
	_kind[_head] = kind
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)
	if landed.is_valid():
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
		if _clock - _born[i] < LIFE:
			n += 1
	return n


## The live streaks as screen segments (two points each), the head of the flight to its tail: what _draw() draws in one call.
func segments() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in _count:
		var age := _clock - _born[i]
		if age >= LIFE:
			continue
		var a := Iso.ground_to_screen(_from[i])
		var b := Iso.ground_to_screen(_to[i])
		var head := clampf(age / (LIFE * 0.6), 0.0, 1.0)
		var tail := clampf((age - LIFE * 0.3) / (LIFE * 0.7), 0.0, 1.0)
		out.append(a.lerp(b, tail * head))
		out.append(a.lerp(b, head))
	return out


func _colours() -> PackedColorArray:
	var out := PackedColorArray()
	for i in _count:
		var age := _clock - _born[i]
		if age >= LIFE:
			continue
		var c: Color = COLOURS[clampi(_kind[i], 0, COLOURS.size() - 1)]
		c.a = 1.0 - clampf(age / LIFE, 0.0, 1.0) * 0.6
		out.append(c)
	return out


func _draw() -> void:
	var seg := segments()
	if seg.is_empty():
		return
	draws += 1
	draw_multiline_colors(seg, _colours(), 1.0)
