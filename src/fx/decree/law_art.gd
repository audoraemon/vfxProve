class_name LawArt
extends RefCounted
## The things the Decree's laws are made of, drawn from one sheet (tools/dev/fx_sheets/decree.py): links of chain, a cuff, slabs of paving that
## turn over, the bronze bell in all its leans, the great seal's stamp, parchment, wax and stakes. One sheet, so whatever one node draws of it is
## one draw call. One pixel of the sheet is one pixel of the game: nothing here is ever scaled or turned.

const SHEET := "res://assets/fx/decree.png"
const PLACES := "res://assets/fx/decree.json"
## The bell's leans in the sheet, in degrees: hung as a bell hangs, and the wrong way up.
const SWING := 21.0
const OVER := 24.0
## Where the ring on the bell's crown lies in its cell (px from the cell's corner), hung and the wrong way up.
const BELL_RING := Vector2(50, 12)
const OVER_RING := Vector2(50, 71)
## Where the stamp's middle lies in its cell.
const STAMP_FOOT := Vector2(76, 154)
const PARCHMENT_INK := Color("3a2412")

static var sheet: Texture2D
static var _cells := {}
static var _link_turns := 16
static var _slab_turns := 8
static var _shades: Array = []


static func on() -> bool:
	if sheet == null and FileAccess.file_exists(PLACES):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		for name: String in d.cells:
			var rects: Array[Rect2] = []
			for c: Array in d.cells[name]:
				rects.append(Rect2(float(c[0]), float(c[1]), float(c[2]), float(c[3])))
			_cells[StringName(name)] = rects
		_link_turns = int(d.link_turns)
		_slab_turns = int(d.slab_turns)
		_shades = d.shades
		sheet = load(SHEET)
	return sheet != null


static func count(name: StringName) -> int:
	return (_cells[name] as Array).size() if on() and _cells.has(name) else 0


## Cell `i` of `name` with its corner at `at`, whole pixels.
static func put(ci: CanvasItem, name: StringName, i: int, at: Vector2, col := Color.WHITE) -> void:
	if not on():
		return
	var r: Rect2 = _cells[name][i]
	ci.draw_texture_rect_region(sheet, Rect2(at.round(), r.size), r, col)


## Cell `i` of `name` with its middle at `at`.
static func middle(ci: CanvasItem, name: StringName, i: int, at: Vector2, col := Color.WHITE) -> void:
	if on():
		put(ci, name, i, at - (_cells[name][i] as Rect2).size * 0.5, col)


## A link of chain at `at`, along `angle` (on the screen); `edge`: turned on its edge, as every second link is.
static func link(ci: CanvasItem, at: Vector2, angle: float, edge: bool, col := Color.WHITE) -> void:
	if not on():
		return
	middle(ci, &"link", posmod(roundi(angle / PI * float(_link_turns)), _link_turns) + (_link_turns if edge else 0), at, col)


## A slab of paving at `at`; `turn`: how far it has turned over (whole turns).
static func slab(ci: CanvasItem, kind: int, at: Vector2, turn: float, col := Color.WHITE) -> void:
	if on():
		middle(ci, &"slab", posmod(kind, 3) * _slab_turns + posmod(floori(turn * float(_slab_turns)), _slab_turns), at, col)


## The bell with the ring on its crown at `ring`, `lean` degrees out of plumb; `over`: hung the wrong way up.
static func bell(ci: CanvasItem, ring: Vector2, lean: float, over := false, col := Color.WHITE) -> void:
	if not on():
		return
	var name := &"bell_over" if over else &"bell"
	var most := OVER if over else SWING
	var n := count(name)
	put(ci, name, clampi(roundi((lean / most * 0.5 + 0.5) * float(n - 1)), 0, n - 1), ring - (OVER_RING if over else BELL_RING), col)


## The shadow on the ground at `at` of something overhead, `half` px to each side.
static func shade(ci: CanvasItem, at: Vector2, half: float, a: float) -> void:
	if not on():
		return
	var i := 0
	while i < _shades.size() - 1 and (float(_shades[i]) + float(_shades[i + 1])) * 0.5 < half:
		i += 1
	middle(ci, &"shade", i, at, Color(1.0, 1.0, 1.0, a))


## A chain hung straight up from `from`, `links` long, every second link on its edge.
static func chain_up(ci: CanvasItem, from: Vector2, links: int, col := Color.WHITE) -> void:
	for i in links:
		link(ci, from - Vector2(0.0, 5.0 * float(i) + 3.0), PI * 0.5, i % 2 == 1, col)


## A strip of parchment, `w` px of writing room between its two rolled ends, its corner at `at`; TAG_H high.
const TAG_H := 19.0
const TAG_END := 12.0
static func tag(ci: CanvasItem, at: Vector2, w: float, col := Color.WHITE) -> void:
	if not on():
		return
	var r: Rect2 = _cells[&"tag"][0]
	var o := at.round()
	ci.draw_texture_rect_region(sheet, Rect2(o, Vector2(TAG_END, TAG_H)), Rect2(r.position, Vector2(TAG_END, TAG_H)), col)
	var x := 0.0
	var mid := r.size.x - TAG_END * 2.0
	while x < w:
		var b := minf(mid, w - x)
		ci.draw_texture_rect_region(sheet, Rect2(o + Vector2(TAG_END + x, 0.0), Vector2(b, TAG_H)), Rect2(r.position + Vector2(TAG_END, 0.0), Vector2(b, TAG_H)), col)
		x += b
	ci.draw_texture_rect_region(sheet, Rect2(o + Vector2(TAG_END + w, 0.0), Vector2(TAG_END, TAG_H)),
		Rect2(r.position + Vector2(r.size.x - TAG_END, 0.0), Vector2(TAG_END, TAG_H)), col)


## `words` in brown ink on parchment, their left end on the line at `at`.
static func ink(ci: CanvasItem, at: Vector2, words: String, size: int, a := 1.0, col := PARCHMENT_INK) -> void:
	ci.draw_string(UiTheme.font_for(size), at.round(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.px(size), Color(col, col.a * a))


## A sheet over `owner`'s own drawing that `draws` (a call that takes the canvas to draw on) fills. The world draws hard pixels; `smooth` is for
## written words, which are letters and not pixels, so words and the parchment under them cannot share a node. The owner asks it to redraw.
static func layer(owner: Node2D, draws: Callable, smooth := false) -> Layer:
	var l := Layer.new()
	l.draws = draws
	if smooth:
		l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	owner.add_child(l)
	return l


class Layer extends Node2D:
	var draws: Callable

	func _draw() -> void:
		draws.call(self)
