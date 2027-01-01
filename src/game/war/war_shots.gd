class_name WarShots
extends Node2D
## The War Field's arrows and bolts (Crusade War, CW24): streaks from a shooter to its target, kept in one ring buffer of at most
## CAP and drawn in a single draw_multiline_colors() call a frame. Never a node per shot. Ground points in, screen drawn (Iso).

enum Kind { ARROW, BOLT, STONE, FIRE }

const CAP := 64
## A streak shows this long; the flight is the first part of it (the head runs from the shooter to the target, the tail follows).
const LIFE := 0.25
const COLOURS := [Color(0.93, 0.88, 0.7), Color(1.0, 0.82, 0.3), Color(0.62, 0.58, 0.54), Color(1.0, 0.6, 0.2)]
## Crusade War 4 (D3): a fire arrow, loosed from the wall at a pot of oil: an arc like a stone's (its flight is as long as the caller says) with a flaming trail, FIRE_SEGMENTS segments a
## shot (the trail's FIRE_SEGMENTS - 1 pieces fade from deep orange to yellow, then the bright head), its top FIRE_ARC_PX screen pixels over the straight line at most.
const FIRE_SEGMENTS := 7
const FIRE_TRAIL := 0.24
const FIRE_ARC_PX := 110.0
## A catapult's stone (Crusade War 2, spec 6.3; a stone one can see since Crusade War 4 Z3): an arc in the same buffer, drawn as the catapult's own loose stone (WarParts.stone) that tumbles as it flies,
## with a short trail of STONE_SEGMENTS fading pieces, dust behind it and its shadow on the ground under it; no node. Its flight is as long as the caller says (add()'s `life`), its top STONE_ARC_PX screen pixels over the straight line at most, and it
## stays in the cup (the catapult draws it there) for the first STONE_HOLD of it, while the arm swings up.
const STONE_SEGMENTS := 3
const STONE_ARC_PX := 70.0
const STONE_TRAIL := 0.12
const STONE_HOLD := WarRig.SLAM
## The dust it draws behind it: a streak along the way it came in pieces of this much of the flight, the widths in px from the stone back; and its shadow on the ground.
const STONE_DUST := 0.018
const STONE_STREAK: Array[float] = [5.0, 4.0, 3.0, 2.0]
const COL_DUST := Color("d9d7d5")
const COL_STONE_SHADOW := Color(0.05, 0.05, 0.08, 0.4)
## Quarter turns of the tumbling stone in one flight.
const STONE_TURNS := 9.0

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
## Told of every shot as it leaves (from, to, kind, seconds in the air): the ear's (WarSound).
var loosed := Callable()
## Told where every streak lands (from, to, kind): WarMoments' sparks. Look only.
var landed := Callable():
	set(to):
		landed = to
		if volley != null:
			volley.landed = to
## The arrows and bolts that fly in an arc and come down with their blow (WarFight): there from the first one on.
var volley: WarVolley = null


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
	_life[_head] = life if (kind == Kind.STONE or kind == Kind.FIRE) and life > 0.0 else LIFE
	_head = (_head + 1) % CAP
	_count = mini(_count + 1, CAP)
	if landed.is_valid() and kind != Kind.STONE and kind != Kind.FIRE:
		landed.call(from, to, kind)
	queue_redraw()


## A shot that flies, and lands in `seconds` (WarVolley): `landed` is told when it does.
func loose(from: Vector2, to: Vector2, kind: int, seconds: float, up_from := 0.0, up_to := 0.0) -> void:
	if volley == null:
		volley = WarVolley.new()
		volley.z_as_relative = true
		volley.z_index = 0
		volley.landed = landed
		add_child(volley)
	volley.loose(from, to, kind, seconds, up_from, up_to)
	if loosed.is_valid():
		loosed.call(from, to, kind, seconds)


## A catapult's stone from the cup `up` screen pixels off the engine's foot at the ground point `from`, to the ground point `to` (raised `up_to` pixels: a place on the wall walk).
func throw_stone(from: Vector2, up: Vector2, to: Vector2, flight: float, up_to := 0.0) -> void:
	add(from + Iso.screen_to_ground(Vector2(up.x, 0.0)), to, Kind.STONE, flight, -up.y, up_to)


## The stones in flight now, each where its middle is on the screen, how many quarter turns it has tumbled, where its shadow lies and where its dust hangs: [{at, turn, ground, dust}] (none while it is still
## in the cup).
func stones() -> Array:
	var out := []
	for i in _count:
		var age := _clock - _born[i]
		if _kind[i] != Kind.STONE or age >= _life[i] or age < STONE_HOLD:
			continue
		var u := _stone_u(i)
		var a := Iso.ground_to_screen(_from[i])
		var b := Iso.ground_to_screen(_to[i])
		var dust := PackedVector2Array()
		for k in STONE_STREAK.size() + 1:
			dust.append(_stone_point(a - Vector2(0.0, _up_from[i]), b - Vector2(0.0, _up_to[i]), maxf(u - STONE_DUST * float(k), 0.0)))
		out.append({"at": _stone_point(a - Vector2(0.0, _up_from[i]), b - Vector2(0.0, _up_to[i]), u), "turn": int(u * STONE_TURNS), "dust": dust,
			"ground": a.lerp(b, u) - Vector2(0.0, _up_to[i] * smoothstep(0.9, 1.0, u))})  # (over the wall it falls on the walk)
	return out


## How much of its way stone `i` has flown.
func _stone_u(i: int) -> float:
	return clampf((_clock - _born[i] - STONE_HOLD) / maxf(_life[i] - STONE_HOLD, 0.01), 0.0, 1.0)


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
			_stone_segments(out, a, b, _stone_u(i))
			continue
		if _kind[i] == Kind.FIRE:
			_fire_segments(out, a, b, clampf(age / _life[i], 0.0, 1.0))
			continue
		var head := clampf(age / (LIFE * 0.6), 0.0, 1.0)
		var tail := clampf((age - LIFE * 0.3) / (LIFE * 0.7), 0.0, 1.0)
		out.append(a.lerp(b, tail * head))
		out.append(a.lerp(b, head))
	return out


## A stone's middle at flight fraction `u`. The arc rises over the straight line by 4u(1-u) of its height.
static func _stone_point(a: Vector2, b: Vector2, u: float) -> Vector2:
	var h := minf(a.distance_to(b) * 0.5, STONE_ARC_PX)
	return a.lerp(b, u) + Vector2(0.0, -h * 4.0 * u * (1.0 - u))


## The trail behind it, STONE_SEGMENTS pieces along the arc, the oldest first.
func _stone_segments(out: PackedVector2Array, a: Vector2, b: Vector2, u: float) -> void:
	for k in STONE_SEGMENTS:
		out.append(_stone_point(a, b, maxf(u - STONE_TRAIL * float(STONE_SEGMENTS - k) / float(STONE_SEGMENTS), 0.0)))
		out.append(_stone_point(a, b, maxf(u - STONE_TRAIL * float(STONE_SEGMENTS - k - 1) / float(STONE_SEGMENTS), 0.0)))


## A fire arrow's segments at flight fraction `u`: the trail behind its head in short pieces along the arc, then the head's own short tick.
func _fire_segments(out: PackedVector2Array, a: Vector2, b: Vector2, u: float) -> void:
	var h := minf(a.distance_to(b) * 0.5, FIRE_ARC_PX)
	var pieces := FIRE_SEGMENTS - 1
	for k in pieces:
		var u0 := maxf(u - FIRE_TRAIL * float(pieces - k) / float(pieces), 0.0)
		var u1 := maxf(u - FIRE_TRAIL * float(pieces - k - 1) / float(pieces), 0.0)
		out.append(a.lerp(b, u0) + Vector2(0.0, -h * 4.0 * u0 * (1.0 - u0)))
		out.append(a.lerp(b, u1) + Vector2(0.0, -h * 4.0 * u1 * (1.0 - u1)))
	var head := a.lerp(b, u) + Vector2(0.0, -h * 4.0 * u * (1.0 - u))
	out.append(head)
	out.append(head + Vector2(1.5, -2.0))


func _colours() -> PackedColorArray:
	var out := PackedColorArray()
	for i in _count:
		var age := _clock - _born[i]
		if age >= _life[i]:
			continue
		var c: Color = COLOURS[clampi(_kind[i], 0, COLOURS.size() - 1)]
		if _kind[i] == Kind.STONE:
			for k in STONE_SEGMENTS:
				out.append(Color(c, 0.2 + 0.2 * float(k)))
			continue
		if _kind[i] == Kind.FIRE:
			var pieces := FIRE_SEGMENTS - 1
			for k in pieces:
				var f := float(k + 1) / float(pieces)
				out.append(Color(1.0, lerpf(0.25, 0.8, f), lerpf(0.05, 0.25, f), lerpf(0.25, 1.0, f)))
			out.append(Color(1.0, 0.95, 0.7))
			continue
		c.a = 1.0 - clampf(age / LIFE, 0.0, 1.0) * 0.6
		out.append(c)
	return out


func _fire_live() -> bool:
	for i in _count:
		if _kind[i] == Kind.FIRE and _clock - _born[i] < _life[i]:
			return true
	return false


func _draw() -> void:
	var seg := segments()
	if seg.is_empty():
		return
	draws += 1
	draw_multiline_colors(seg, _colours(), 2.0 if _fire_live() else 1.0)  # (a fire arrow's trail is drawn a little wider)
	for s: Dictionary in stones():
		_draw_stone(s)


## The stone itself, on whole pixels, turned by quarters so its pixels stay square (a plain one where the parts are absent), over its shadow and its dust.
func _draw_stone(s: Dictionary) -> void:
	var at: Vector2 = s.at
	var turn: int = s.turn
	var under: Vector2 = (s.ground as Vector2).round()
	draw_rect(Rect2(under + Vector2(-5.0, -1.0), Vector2(10.0, 3.0)), COL_STONE_SHADOW)
	draw_rect(Rect2(under + Vector2(-3.0, -2.0), Vector2(6.0, 5.0)), COL_STONE_SHADOW)
	for k in STONE_STREAK.size():
		draw_line(s.dust[k], s.dust[k + 1], Color(COL_DUST, 0.6 - 0.12 * float(k)), STONE_STREAK[k])
	var stone := WarParts.stone()
	if stone.is_empty():
		draw_circle(at.round(), 3.5, COLOURS[Kind.STONE])
		return
	draw_set_transform(at.round(), float(turn % 4) * PI * 0.5)
	draw_texture_rect_region(stone.tex, Rect2(-(stone.pivot as Vector2), (stone.rect as Rect2).size), stone.rect, Color.WHITE, false, false)
	draw_set_transform(Vector2.ZERO)
