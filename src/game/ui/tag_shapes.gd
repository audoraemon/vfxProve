extends RefCounted
## The shapes of the map's tags (Hud), gathered and painted as one list of triangles: a tag's diamond with its dark edge, or the arrow at the frame's edge on its disc. Each shape is laid out once and set down
## where it belongs. A war shows twenty tags, and a polygon and a line of its own for each of them was a buffer and a draw call each, nearly every frame (the Battle Line, Task 14).
## One list holds diamonds or arrows, not both: paint() what is gathered before the other kind.

## A diamond's corners: four of the face, then an outer and an inner one at each corner of its edge.
const MARK_CORNERS := 12
## An arrow's corners: its disc, the disc's rim (an inner and an outer one at each joint), the triangle, the triangle's edge.
const DISC := 32
const RIM := 23
const ARROW_CORNERS := DISC + RIM * 2 + 3 + 6
const DISC_R := 10.0
const DISC_BACK := 5.0

## The dark line round every mark, and an arrow's disc (Hud.MARK_EDGE).
const EDGE := Color(0.04, 0.04, 0.06, 0.9)

static var _shapes := {}  # a diamond by its size; the arrow by 0.0 (its tip at the origin, pointing right)
static var _rows := {}  # the corners' colours of one shape, by its colour and its corners
static var _tris := {}  # by the corners of a shape: the triangles of as many of them as were ever painted at once

var _at := PackedVector2Array()
var _cols := PackedColorArray()
var _each := MARK_CORNERS


## A diamond centred on `c`, `r` each way (Hud.mark_shape), with a dark line round it.
func mark(c: Vector2, r: float, col: Color) -> void:
	_each = MARK_CORNERS
	if not _shapes.has(r):
		var face := PackedVector2Array([Vector2(0.0, -r), Vector2(r, 0.0), Vector2(0.0, r), Vector2(-r, 0.0)])
		_shapes[r] = face + _line_round(face, 1.0)
	_at.append_array(Transform2D(0.0, c) * (_shapes[r] as PackedVector2Array))
	_cols.append_array(_row(col, MARK_CORNERS))


## An arrow with its tip at `at`, pointing along `dir` (Hud.arrow_shape): on a dark disc with a rim in a darker shade of its colour, so it stands out from the town's warm roofs and stalls.
func arrow(at: Vector2, dir: Vector2, col: Color) -> void:
	_each = ARROW_CORNERS
	if not _shapes.has(0.0):
		var mid := Vector2(-DISC_BACK, 0.0)
		var disc := PackedVector2Array()
		for k in DISC:
			disc.append(mid + Vector2.from_angle(TAU * float(k) / float(DISC)) * DISC_R)
		var round_ := PackedVector2Array()
		for k in RIM:
			round_.append(mid + Vector2.from_angle(TAU * float(k) / float(RIM)) * DISC_R)
		var face := PackedVector2Array([Vector2.ZERO, Vector2(-10.0, 6.0), Vector2(-10.0, -6.0)])
		_shapes[0.0] = disc + _line_round(round_, 1.0) + face + _line_round(face, 1.0)
	_at.append_array(Transform2D(dir, Vector2(-dir.y, dir.x), at) * (_shapes[0.0] as PackedVector2Array))
	_cols.append_array(_row(col, ARROW_CORNERS))


## Everything gathered, on `on`; the list is empty after it.
func paint(on: CanvasItem) -> void:
	var n := _at.size() / _each
	if n > 0:
		var one := _mark_tris() if _each == MARK_CORNERS else _arrow_tris()
		var all: PackedInt32Array = _tris.get(_each, PackedInt32Array())
		for i in range(all.size() / one.size(), n):
			for k in one:
				all.append(i * _each + k)
		_tris[_each] = all
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), all.slice(0, n * one.size()), _at, _cols)
	_at = PackedVector2Array()
	_cols = PackedColorArray()


## An outer and an inner corner at each corner of the closed line round `pts`, `wide` across, its joints mitred.
static func _line_round(pts: PackedVector2Array, wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in pts.size():
		var was := (pts[k] - pts[k - 1]).normalized()
		var next := (pts[(k + 1) % pts.size()] - pts[k]).normalized()
		var off := (was.orthogonal() + next.orthogonal()).normalized()
		off *= wide * 0.5 / off.dot(was.orthogonal())
		out.append(pts[k] + off)
		out.append(pts[k] - off)
	return out


## The colours of a shape's corners in the tag's colour `col`.
static func _row(col: Color, corners: int) -> PackedColorArray:
	var key := Vector2i(col.to_rgba32(), corners)
	if not _rows.has(key):
		var row := PackedColorArray()
		row.resize(corners)
		row.fill(EDGE)
		var face := 0 if corners == MARK_CORNERS else DISC + RIM * 2
		for k in 4 if corners == MARK_CORNERS else 3:
			row[face + k] = col
		for k in 0 if corners == MARK_CORNERS else RIM * 2:
			row[DISC + k] = col.darkened(0.4)
		_rows[key] = row
	return _rows[key]


static func _mark_tris() -> PackedInt32Array:
	return _fan(0, 4) + _band(4, 4)


static func _arrow_tris() -> PackedInt32Array:
	return _fan(0, DISC) + _band(DISC, RIM) + _fan(DISC + RIM * 2, 3) + _band(DISC + RIM * 2 + 3, 3)


## The triangles of a face of `n` corners from `first` on, and of a closed line of `n` joints from `first` on.
static func _fan(first: int, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in range(1, n - 1):
		out.append_array(PackedInt32Array([first, first + k, first + k + 1]))
	return out


static func _band(first: int, n: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for k in n:
		var a := first + k * 2
		var b := first + (k + 1) % n * 2
		out.append_array(PackedInt32Array([a, a + 1, b + 1, a, b + 1, b]))
	return out
