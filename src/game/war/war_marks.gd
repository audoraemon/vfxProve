class_name WarMarks
extends Node2D
## The War Field's side marks (Crusade War spec 10.1, CW30-CW32): one node, one `_draw` a frame, below the figures and above the ground.
## Every squad has a ground ring and a pennant in its side's colour (gold for Halcyon, the god's for ours); a figure away from its squad
## (the Champion, a priest, a bearer, the Prophet, the ram, a straggler over WarSquad.STRAGGLE) carries its own ring; a turned or raised
## figure is added with a `side_of` Callable that is read each draw, so a whisper's end gives the gold back. Rings and pennants keep a
## fixed screen size (the world size is the pixel size over the camera's zoom). A god colour that clashes with gold (WarPalette.clashes)
## gets a dark outline under each of its rings and its pennant, and a diamond glyph on its pennant. The sides also differ by shape, not only
## by hue: every Halcyon pennant carries the sun-cross glyph (art director's ruling, any god, any zoom). The buffers are reused: nothing is
## allocated per frame.
##
## Place it at the ORIGIN of the figures' parent (position 0, no rotation or scale): the marks are in the same screen space as the figures'
## own positions (Iso.ground_to_screen), below the figures and above the ground.

const RING_PX_SQUAD := 28.0
const RING_PX_FIGURE := 10.0
## The ring is a ground ellipse: this tall for its width.
const RING_FLAT := 0.5
const RING_LINE_PX := 1.5
const PENNANT_POLE_PX := 14.0
const PENNANT_FLAG_PX := Vector2(7.0, 5.0)
const OUTLINE := Color(0.05, 0.04, 0.06, 0.9)
const SEGMENTS := 24

## When above 0, the camera's zoom as given (tests, a capture); else read from the canvas transform.
var zoom := 0.0

var _squads: Array[WarSquad] = []
var _figs: Array = []
var _sides: Array[Callable] = []
## The frame's plan, filled by _collect(): ring centres (in screen space, Iso.ground_to_screen of the ground point), their radius in screen px and colour; pennant feet and colour.
var _ring_pos := PackedVector2Array()
var _ring_px := PackedFloat32Array()
var _ring_col := PackedColorArray()
var _pen_pos := PackedVector2Array()
var _pen_col := PackedColorArray()
## Which rings and pennants take the dark outline (our marks under a god colour that clashes with gold), and each pennant's glyph.
var _ring_outline := PackedByteArray()
var _pen_outline := PackedByteArray()
var _pen_glyph := PackedByteArray()
var _tri := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _dia := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])

## The pennant glyphs: the sun-cross on Halcyon's, the diamond on ours under a clashing god colour, none otherwise.
enum Glyph { NONE, SUN_CROSS, DIAMOND }


func add_squad(s: WarSquad) -> void:
	if not _squads.has(s):
		_squads.append(s)


## A figure (a Person, the ram, a risen Visitor: anything with a ground_pos) that carries its own ring; `side_of.call() -> int` is read
## each draw (WarMarks.allegiance(p) for a Person).
func add_figure(p: Variant, side_of: Callable) -> void:
	for i in _figs.size():
		if _figs[i] == p:
			_sides[i] = side_of
			return
	_figs.append(p)
	_sides.append(side_of)


## Take a squad or a figure off the layer.
func remove(x: Variant) -> void:
	if x is WarSquad:
		_squads.erase(x)
		return
	for i in _figs.size():
		if _figs[i] == x:
			_figs.remove_at(i)
			_sides.remove_at(i)
			return


func clear() -> void:
	_squads.clear()
	_figs.clear()
	_sides.clear()


## The side a Person's mark shows now: an override a director set (turned, raised) first; a whisper's order makes him ours; else his side.
static func allegiance(p: Person) -> int:
	if p.war_side_mark >= 0:
		return p.war_side_mark
	if p.whisper_held():
		return WarSquad.SIDE_OURS
	return p.side


func _zoom() -> float:
	if zoom > 0.0:
		return zoom
	if is_inside_tree():
		return maxf(get_canvas_transform().get_scale().x, 0.05)
	return 1.0


## The world radius of a ring of `px` screen pixels at the current zoom.
func world_radius(px: float) -> float:
	return px / _zoom()


func ring_count() -> int:
	return _ring_pos.size()


func pennant_count() -> int:
	return _pen_pos.size()


## The ring's centre as a ground point.
func ring_at(i: int) -> Vector2:
	return Iso.screen_to_ground(_ring_pos[i])


func ring_px(i: int) -> float:
	return _ring_px[i]


func ring_colour(i: int) -> Color:
	return _ring_col[i]


func pennant_colour(i: int) -> Color:
	return _pen_col[i]


## Work out this frame's rings and pennants into the reused buffers.
func _collect() -> void:
	_ring_pos.resize(0)
	_ring_px.resize(0)
	_ring_col.resize(0)
	_pen_pos.resize(0)
	_pen_col.resize(0)
	_ring_outline.resize(0)
	_pen_outline.resize(0)
	_pen_glyph.resize(0)
	var clash := WarPalette.clashes(WarPalette.god_colour())
	for s in _squads:
		var sum := Vector2.ZERO
		var n := 0
		for p in s.roster():
			if is_instance_valid(p) and p.is_alive():
				sum += p.ground_pos
				n += 1
		if n == 0:
			continue
		var c := sum / float(n)
		var col := WarPalette.side_colour(s.side)
		var ours := s.side == WarSquad.SIDE_OURS
		if not s.in_battalion():  # a block's member has no ring or pennant of its own: the block's one banner (WarBanners) is its mark (CW2 round 2)
			_ring_pos.append(Iso.ground_to_screen(c))
			_ring_px.append(RING_PX_SQUAD)
			_ring_col.append(col)
			_pen_pos.append(Iso.ground_to_screen(c))
			_pen_col.append(col)
			_pen_outline.append(1 if clash and ours else 0)
			_pen_glyph.append(Glyph.SUN_CROSS if s.side == WarSquad.SIDE_HALCYON else (Glyph.DIAMOND if clash and ours else Glyph.NONE))
			_ring_outline.append(1 if clash and ours else 0)
		var lead := s.lead()
		for p in s.roster():
			if not is_instance_valid(p) or not p.is_alive():
				continue
			if s.role_of(p) != "" or p.ground_pos.distance_to(lead) > WarSquad.STRAGGLE:
				_ring_pos.append(Iso.ground_to_screen(p.ground_pos))
				_ring_px.append(RING_PX_FIGURE)
				var a := allegiance(p)
				_ring_col.append(WarPalette.side_colour(a))
				_ring_outline.append(1 if clash and a == WarSquad.SIDE_OURS else 0)
	for i in _figs.size():
		var f: Variant = _figs[i]
		if not is_instance_valid(f) or not ("ground_pos" in f):
			continue
		if f.has_method("is_alive") and not f.is_alive():
			continue
		var side_of: Callable = _sides[i]
		var side := int(side_of.call()) if side_of.is_valid() else 0
		_ring_pos.append(Iso.ground_to_screen(f.ground_pos))
		_ring_px.append(RING_PX_FIGURE)
		_ring_col.append(WarPalette.side_colour(side))
		_ring_outline.append(1 if clash and side == WarSquad.SIDE_OURS else 0)


## The world radius ring `i` is drawn at: its screen pixels over the zoom (what _draw uses).
func draw_radius(i: int) -> float:
	return world_radius(_ring_px[i])


func ring_outlined(i: int) -> bool:
	return _ring_outline[i] != 0


func pennant_glyph(i: int) -> int:
	return _pen_glyph[i]


func pennant_outlined(i: int) -> bool:
	return _pen_outline[i] != 0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_collect()
	var z := _zoom()
	for i in _ring_pos.size():
		var r := draw_radius(i)
		draw_set_transform(_ring_pos[i], 0.0, Vector2(1.0, RING_FLAT))
		if _ring_outline[i] != 0:
			draw_arc(Vector2.ZERO, r, 0.0, TAU, SEGMENTS, OUTLINE, (RING_LINE_PX + 2.0) / z)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, SEGMENTS, _ring_col[i], RING_LINE_PX / z)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in _pen_pos.size():
		var foot := _pen_pos[i]
		var top := foot + Vector2(0.0, -PENNANT_POLE_PX / z)
		var fl := PENNANT_FLAG_PX / z
		if _pen_outline[i] != 0:
			draw_line(foot, top, OUTLINE, 3.0 / z)
		draw_line(foot, top, _pen_col[i], 1.0 / z)
		_tri[0] = top
		_tri[1] = top + Vector2(fl.x, fl.y * 0.5)
		_tri[2] = top + Vector2(0.0, fl.y)
		draw_colored_polygon(_tri, _pen_col[i])
		var m := top + Vector2(fl.x * 0.3, fl.y * 0.5)
		match _pen_glyph[i]:
			Glyph.SUN_CROSS:
				# Halcyon's sun-cross: a dark cross on the gold flag, so the sides differ by shape at any god colour.
				var g := fl.y * 0.3
				draw_line(m - Vector2(g, 0.0), m + Vector2(g, 0.0), OUTLINE, 1.0 / z)
				draw_line(m - Vector2(0.0, g), m + Vector2(0.0, g), OUTLINE, 1.0 / z)
			Glyph.DIAMOND:
				var g2 := fl.y * 0.28
				_dia[0] = m + Vector2(0.0, -g2)
				_dia[1] = m + Vector2(g2, 0.0)
				_dia[2] = m + Vector2(0.0, g2)
				_dia[3] = m + Vector2(-g2, 0.0)
				draw_colored_polygon(_dia, OUTLINE)
