class_name WarBanners
extends Node2D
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

var _d: CrusadeDirector
var _t := 0.0
var _poly := PackedVector2Array()
var _inner := PackedVector2Array()
## How many banners the last draw carried (a test reads it).
var drawn := 0


func _init() -> void:
	_poly.resize(SEGMENTS * 2 + 2)
	_inner.resize(SEGMENTS * 2 + 2)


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
	var t__ := BPX155.begin()
	_draw__raw()
	BPX155.add(&"d:war_banners", t__)
	BPX155.count(&"nd:war_banners")


func _draw__raw() -> void:
	drawn = 0
	if _d == null:
		return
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


func _banner(p: Person, facing: Vector2, halcyon: bool, index: int, scale: float) -> void:
	var feet := p.foot_px()
	var ahead := Iso.ground_to_screen(p.ground_pos + facing) - feet
	var stream := -1.0 if ahead.x >= 0.0 else 1.0  # the flag flies back from the way he faces
	var base := feet + Vector2(4.0 * -stream, -5.0)
	var top := base + Vector2(0.0, -POLE_PX * scale)
	var cloth := IVORY if halcyon else WarPalette.god_colour()
	var edge := GOLD if halcyon else cloth.darkened(0.45)
	draw_line(base, top, TRIM, 3.0 if scale <= 1.0 else 4.0)
	draw_line(base, top, POLE, 1.0 if scale <= 1.0 else 2.0)
	draw_circle(top + Vector2(0.0, -1.5), 1.6 * scale, GOLD)
	for i in SEGMENTS + 1:
		var f := float(i) / float(SEGMENTS)
		var wave := sin(_t * 6.0 - f * 3.2 + float(index)) * 1.6 * f * scale
		var x := stream * FLAG_W * scale * f
		_poly[i] = top + Vector2(x, wave)
		_poly[SEGMENTS * 2 + 1 - i] = top + Vector2(x, (FLAG_H - f * 2.0) * scale + wave)
	draw_colored_polygon(_poly, TRIM)
	for i in _inner.size():
		_inner[i] = top + (_poly[i] - top) * 0.86 + Vector2(0.0, 0.7)
	draw_colored_polygon(_inner, cloth)
	draw_line(_inner[SEGMENTS * 2 + 1], _inner[0], edge, 1.0)
	if halcyon:
		var m := (_inner[SEGMENTS / 2] + _inner[SEGMENTS * 2 + 1 - SEGMENTS / 2]) * 0.5
		draw_line(m - Vector2(2.2, 0.0), m + Vector2(2.2, 0.0), TRIM, 1.0)
		draw_line(m - Vector2(0.0, 2.2), m + Vector2(0.0, 2.2), TRIM, 1.0)
