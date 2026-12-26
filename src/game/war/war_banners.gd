class_name WarBanners
extends Node2D
const BPFwar_banners := preload("res://src/core/bench_prof.gd")
const BPX155 := preload("res://src/core/bench_prof.gd")
## The banner at the front of every column (Crusade War polish round, lane F): a pole and a flag in the squad's colours (Halcyon's ivory and gold with
## the sun-cross, our god's colour), carried by the figure in the squad's first slot so it leads the column and stands at the middle of the front rank
## when the squad forms a line. One node, one `_draw` a frame, above the figures. The flag streams behind the march and ripples; nothing is allocated per frame.

## A battalion's one banner is drawn this much larger than a lone squad's (CW2-4): the block's colours read from afar.
const BATTALION_BANNER_SCALE := 1.5
const POLE_PX := 31.0
const FLAG_W := 14.0
const FLAG_H := 9.0
const SEGMENTS := 4
const POLE := Color(0.3, 0.2, 0.12)
const TRIM := Color(0.05, 0.04, 0.06, 0.9)
const IVORY := Color("efe6c8")
const GOLD := Color("e8c040")

## The knob on the pole's top is a disc of this many corners; and how many corners a banner has in all.
const KNOB := 14
const CORNERS := 8 + KNOB + (SEGMENTS * 2 + 2) * 2 + 12

var _d: CrusadeDirector
var _t := 0.0
var _poly := PackedVector2Array()
var _inner := PackedVector2Array()
## The hem at the pole and the two arms of Halcyon's cross, four corners each.
var _ends := PackedVector2Array()
## One draw's corners and their colours; the triangles of as many banners as were ever drawn at once, and how many corners of them one banner takes.
var _at := PackedVector2Array()
var _cols := PackedColorArray()
var _tris := PackedInt32Array()
var _tri_n := 0
## What is the same at every draw, made once: the pole by its size, the colours by the banner's side.
var _still := {}
var _rows := {}
## The picture's ground (with room for a banner whose bearer stands just outside it).
var _shown := Rect2()
## How many banners the last draw carried (a test reads it), those outside the picture too.
var drawn := 0


func _init() -> void:
	_poly.resize(SEGMENTS * 2 + 2)
	_inner.resize(SEGMENTS * 2 + 2)
	_ends.resize(12)


func setup(d: CrusadeDirector) -> WarBanners:
	_d = d
	return self


func _process(delta: float) -> void:
	var t__ := BPX155.begin()
	_process__raw(delta)
	BPX155.add(&"p:war_banners", t__)


func _process__raw(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var t__ := BPFwar_banners.begin()
	_draw__war_banners()
	BPFwar_banners.add(&"f:war_banners._draw", t__)
	BPFwar_banners.count(&"nf:war_banners._draw")


func _draw__war_banners() -> void:
	var t__ := BPX155.begin()
	_draw__raw()
	BPX155.add(&"d:war_banners", t__)
	BPX155.count(&"nd:war_banners")


func _draw__raw() -> void:
	drawn = 0
	if _d == null:
		return
	_at.resize(0)
	_cols.resize(0)
	_shown = (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow((POLE_PX + FLAG_W) * BATTALION_BANNER_SCALE + 8.0)
	for b: WarBattalion in _d.battalions:
		var m := b.members()
		var p := b.banner_carrier()
		if p == null or m.is_empty():
			continue
		drawn += 1
		_banner(p, b.facing, m[0].side == WarSquad.SIDE_HALCYON, m[0].index, BATTALION_BANNER_SCALE)
	for list: Array in [_d.halcyon, _d.ours]:
		for sq: WarSquad in list:
			var p := sq.banner_carrier()  # (null for a squad in a battalion: its block carries the banner)
			if p == null:
				continue
			drawn += 1
			_banner(p, sq.facing, sq.side == WarSquad.SIDE_HALCYON, sq.index, BATTALION_BANNER_SCALE if sq.in_company() else 1.0)  # (P19: a company shows one, as a block does)
	if _at.is_empty():
		return
	var one := _cuts() if _tris.is_empty() else _tris.slice(0, _tri_n)
	_tri_n = one.size()
	var n := _at.size() / CORNERS
	for i in range(_tris.size() / _tri_n, n):
		for k in one:
			_tris.append(i * CORNERS + k)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tris.slice(0, n * _tri_n), _at, _cols)


## One banner's corners and colours at the end of the draw's lists: every banner is the same number of triangles in one draw (the Battle Line, Task 14: a banner was three polygons and up to five lines, each a
## call of its own). What lies outside the picture is left out.
func _banner(p: Person, facing: Vector2, halcyon: bool, index: int, scale: float) -> void:
	var feet := p.foot_px()
	if not _shown.has_point(feet):
		return
	var ahead := Iso.ground_to_screen(p.ground_pos + facing) - feet
	var stream := -1.0 if ahead.x >= 0.0 else 1.0  # the flag flies back from the way he faces
	var base := feet + Vector2(4.0 * -stream, -5.0)
	var top := base + Vector2(0.0, -POLE_PX * scale)
	var still := _still_shape(scale)
	_at.append_array(Transform2D(0.0, top) * still)
	for i in SEGMENTS + 1:
		var f := float(i) / float(SEGMENTS)
		var wave := sin(_t * 6.0 - f * 3.2 + float(index)) * 1.6 * f * scale
		var x := stream * FLAG_W * scale * f
		_poly[i] = top + Vector2(x, wave)
		_poly[SEGMENTS * 2 + 1 - i] = top + Vector2(x, (FLAG_H - f * 2.0) * scale + wave)
	_at.append_array(_poly)
	for i in _inner.size():
		_inner[i] = top + (_poly[i] - top) * 0.86 + Vector2(0.0, 0.7)
	_at.append_array(_inner)
	var a := _inner[SEGMENTS * 2 + 1]
	var b := _inner[0]
	var m := (_inner[SEGMENTS / 2] + _inner[SEGMENTS * 2 + 1 - SEGMENTS / 2]) * 0.5
	var arm := 2.2 if halcyon else 0.0
	var wide := 0.5 if halcyon else 0.0
	_ends[0] = a + Vector2(-0.5, 0.0)
	_ends[1] = a + Vector2(0.5, 0.0)
	_ends[2] = b + Vector2(0.5, 0.0)
	_ends[3] = b + Vector2(-0.5, 0.0)
	_ends[4] = m + Vector2(-arm, -wide)
	_ends[5] = m + Vector2(arm, -wide)
	_ends[6] = m + Vector2(arm, wide)
	_ends[7] = m + Vector2(-arm, wide)
	_ends[8] = m + Vector2(-wide, -arm)
	_ends[9] = m + Vector2(wide, -arm)
	_ends[10] = m + Vector2(wide, arm)
	_ends[11] = m + Vector2(-wide, arm)
	_at.append_array(_ends)
	_cols.append_array(_colours_of(halcyon, IVORY if halcyon else WarPalette.god_colour()))


## The pole, its dark edge and its knob about the pole's top, for a banner of this size: the same at every draw.
func _still_shape(scale: float) -> PackedVector2Array:
	if not _still.has(scale):
		var out := PackedVector2Array()
		for half: float in [1.5 if scale <= 1.0 else 2.0, 0.5 if scale <= 1.0 else 1.0]:
			out.append_array([Vector2(-half, POLE_PX * scale), Vector2(half, POLE_PX * scale), Vector2(half, 0.0), Vector2(-half, 0.0)])
		for k in KNOB:
			out.append(Vector2(0.0, -1.5) + Vector2.from_angle(TAU * float(k) / float(KNOB)) * 1.6 * scale)
		_still[scale] = out
	return _still[scale]


## The colours of a banner's corners, for its side and its god.
func _colours_of(halcyon: bool, cloth: Color) -> PackedColorArray:
	var key := Vector2i(cloth.to_rgba32(), 1 if halcyon else 0)
	if not _rows.has(key):
		var out := PackedColorArray()
		for part: Array in [[4, TRIM], [4, POLE], [KNOB, GOLD], [SEGMENTS * 2 + 2, TRIM], [SEGMENTS * 2 + 2, cloth], [4, GOLD if halcyon else cloth.darkened(0.45)], [8, TRIM]]:
			for k: int in part[0]:
				out.append(part[1])
		_rows[key] = out
	return _rows[key]


## The triangles of one banner's corners, in the order they are laid on each other: the pole's edge, the pole, the knob, the flag's dark edge, its cloth, the hem at the pole, the cross.
static func _cuts() -> PackedInt32Array:
	var out := PackedInt32Array([0, 1, 2, 0, 2, 3, 4, 5, 6, 4, 6, 7])
	for k in range(1, KNOB - 1):
		out.append_array(PackedInt32Array([8, 8 + k, 9 + k]))
	var from := 8 + KNOB
	for part in 2:
		for i in SEGMENTS:
			var a := from + i
			var c := from + SEGMENTS * 2 + 1 - i
			out.append_array(PackedInt32Array([a, a + 1, c - 1, a, c - 1, c]))
		from += SEGMENTS * 2 + 2
	for part in 3:
		out.append_array(PackedInt32Array([from, from + 1, from + 2, from, from + 2, from + 3]))
		from += 4
	return out
