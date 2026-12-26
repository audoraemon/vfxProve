class_name WarFlags
extends Node2D
const BPX163 := preload("res://src/core/bench_prof.gd")
## The War Field's banners (polish lane M): the god's banner the survivors raise on a win, Halcyon's sun banner that goes up over the gate on a loss, and the
## banner a routing squad drops. Drawn in code in the field's pixel style (a 1 px pole, cloth in 1 px columns that ripple, a dark edge, one emblem), so there
## is no art file to carry: at most CAP flags live in one node and one `_draw` pass. The raise runs on real time (Engine.time_scale divided out), so the ending's
## slow motion does not stretch it. Ground points in, screen drawn (Iso).

enum Kind { GOD, SUN, FALLEN }

const CAP := 8
const POLE := Color(0.2, 0.13, 0.08)
const EDGE := Color(0.08, 0.06, 0.07)
const SUN_FIELD := Color(0.95, 0.92, 0.82)
const SUN_GOLD := Color(0.91, 0.75, 0.25)
## Pole height and cloth size in px (world px; the camera scales them with everything else), by kind.
const SIZES := {Kind.GOD: [46.0, Vector2(20.0, 13.0)], Kind.SUN: [116.0, Vector2(38.0, 56.0)], Kind.FALLEN: [0.0, Vector2(11.0, 7.0)]}

var _kind: Array[int] = []
var _at: Array[Vector2] = []
var _col: Array[Color] = []
var _t: Array[float] = []
var _rise: Array[float] = []
var _life: Array[float] = []
var draws := 0
## Callable(at) -> bool: whether the ground at `at` has fallen away (WarMoments sets it): a dropped banner goes down with it, none is laid there.
var gone := Callable()


## The god's banner going up at `at` over `seconds` real seconds, in the god's colour.
func raise_god(at: Vector2, colour: Color, seconds := 1.8) -> void:
	_add(Kind.GOD, at, colour, seconds, -1.0)


## Halcyon's sun banner going up over the gate at `at`.
func raise_sun(at: Vector2, seconds := 2.2) -> void:
	_add(Kind.SUN, at, SUN_FIELD, seconds, -1.0)


## A banner dropped at `at` by a routing squad, lying there `life` seconds then gone.
func drop(at: Vector2, colour: Color, life := 24.0) -> void:
	if gone.is_valid() and bool(gone.call(at)):
		return
	_add(Kind.FALLEN, at, colour, 0.0, life)


func _add(kind: int, at: Vector2, col: Color, rise: float, life: float) -> void:
	if _kind.size() >= CAP:
		var oldest := 0
		for i in _kind.size():
			if _life[i] >= 0.0:  # a dropped banner goes first, then the oldest
				oldest = i
				break
		_remove(oldest)
	_kind.append(kind)
	_at.append(at)
	_col.append(col)
	_t.append(0.0)
	_rise.append(rise)
	_life.append(life)
	queue_redraw()


func _remove(i: int) -> void:
	_kind.remove_at(i)
	_at.remove_at(i)
	_col.remove_at(i)
	_t.remove_at(i)
	_rise.remove_at(i)
	_life.remove_at(i)
	queue_redraw()  # (the last one too: step() asks for no picture of an empty list)


func count() -> int:
	return _kind.size()


## How many of `kind` are up now.
func of_kind(kind: int) -> int:
	var n := 0
	for k in _kind:
		if k == kind:
			n += 1
	return n


## How far banner `i` has risen, 0 (at the foot) to 1 (at the top of its pole); a fallen one is 1.
func risen(i: int) -> float:
	if _kind[i] == Kind.FALLEN or _rise[i] <= 0.0:
		return 1.0
	var k := clampf(_t[i] / _rise[i], 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


func _process(delta: float) -> void:
	var t__ := BPX163.begin()
	_process__raw(delta)
	BPX163.add(&"p:war_flags", t__)


func _process__raw(delta: float) -> void:
	step(delta / maxf(Engine.time_scale, 0.05))


func step(delta: float) -> void:
	var i := 0
	while i < _kind.size():
		_t[i] += delta
		if _life[i] >= 0.0 and (_t[i] >= _life[i] or (_kind[i] == Kind.FALLEN and gone.is_valid() and bool(gone.call(_at[i])))):
			_remove(i)
			continue
		i += 1
	if not _kind.is_empty():
		queue_redraw()


func _draw() -> void:
	var t__ := BPX163.begin()
	_draw__raw()
	BPX163.add(&"d:war_flags", t__)
	BPX163.count(&"nd:war_flags")


func _draw__raw() -> void:
	if _kind.is_empty():
		return
	draws += 1
	for i in _kind.size():
		var base := Iso.ground_to_screen(_at[i])
		match _kind[i]:
			Kind.FALLEN:
				_draw_fallen(i, base)
			_:
				_draw_standing(i, base)


func _wave(i: int, x: float, amp: float) -> float:
	return roundf(sin(_t[i] * 5.0 + x * 0.55) * amp * minf(x / 6.0, 1.0))


func _draw_standing(i: int, base: Vector2) -> void:
	var size: Array = SIZES[_kind[i]]
	var pole_h: float = size[0]
	var cloth: Vector2 = size[1]
	var up := pole_h * risen(i)
	var top := base - Vector2(0.0, up)
	draw_rect(Rect2(base.x - 1.0, top.y, 2.0, up), POLE)
	draw_rect(Rect2(base.x - 2.0, top.y - 2.0, 4.0, 2.0), SUN_GOLD if _kind[i] == Kind.SUN else POLE)
	if up < cloth.y * 0.6:
		return  # the cloth is not clear of the ground yet
	var sun := _kind[i] == Kind.SUN
	var field := _col[i]
	var gold := SUN_GOLD
	var amp := 2.0 if sun else 1.0
	var w := int(cloth.x)
	for x in w:
		var y := top.y + 1.0 + _wave(i, float(x), amp)
		draw_rect(Rect2(base.x + 1.0 + float(x), y, 1.0, cloth.y), field)
		draw_rect(Rect2(base.x + 1.0 + float(x), y, 1.0, 1.0), EDGE)
		draw_rect(Rect2(base.x + 1.0 + float(x), y + cloth.y - 1.0, 1.0, 1.0), EDGE)
		if sun:
			draw_rect(Rect2(base.x + 1.0 + float(x), y + cloth.y - 3.0, 1.0, 2.0), gold)  # a gold hem
	draw_rect(Rect2(base.x + 1.0, top.y + 1.0, 1.0, cloth.y), EDGE)
	var cx := cloth.x * 0.5
	var cy := cloth.y * 0.5
	if sun:
		_sun_emblem(i, base, top, cx, cy - 2.0)
	else:
		_god_emblem(i, base, top, cx, cy)


## A diamond in a lighter shade of the god's colour.
func _god_emblem(i: int, base: Vector2, top: Vector2, cx: float, cy: float) -> void:
	var light := _col[i].lightened(0.55)
	for dx in range(-3, 4):
		var half := 3 - absi(dx)
		var x := cx + float(dx)
		var y := top.y + 1.0 + _wave(i, x, 1.0) + cy - float(half)
		draw_rect(Rect2(base.x + 1.0 + x, y, 1.0, float(half * 2 + 1)), light)


## A gold disc with eight short rays: the sun of Halcyon.
func _sun_emblem(i: int, base: Vector2, top: Vector2, cx: float, cy: float) -> void:
	var r := 5
	for dx in range(-r, r + 1):
		var half := int(floor(sqrt(float(r * r - dx * dx))))
		var x := cx + float(dx)
		var y := top.y + 1.0 + _wave(i, x, 2.0) + cy - float(half)
		draw_rect(Rect2(base.x + 1.0 + x, y, 1.0, float(half * 2 + 1)), SUN_GOLD)
	for a in 8:
		var dir := Vector2.from_angle(float(a) * TAU / 8.0)
		var p := dir * 8.0
		var x := cx + p.x
		var y := top.y + 1.0 + _wave(i, x, 2.0) + cy + p.y
		draw_rect(Rect2(base.x + 1.0 + x - 0.5, y - 0.5, 1.5, 1.5), SUN_GOLD)


func _draw_fallen(i: int, base: Vector2) -> void:
	var fade := clampf((_life[i] - _t[i]) / 3.0, 0.0, 1.0)
	var pole := POLE
	pole.a = fade
	var field := _col[i]
	field.a = fade
	draw_line(base, base + Vector2(13.0, 5.0), pole, 1.0)
	var along := Vector2(1.0, 0.38)
	for x in 10:
		var p := base + Vector2(2.0, 0.0) + along * float(x) + Vector2(0.0, 1.0 + float(x % 3))
		draw_rect(Rect2(p, Vector2(1.0, 3.0)), field)
	var edge := EDGE
	edge.a = fade
	draw_rect(Rect2(base + Vector2(2.0, 1.0), Vector2(10.0, 1.0)), edge)
