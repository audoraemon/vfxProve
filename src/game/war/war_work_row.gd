class_name WarWorkRow
extends Node2D
## A row of field works along the ground, in lengths drawn by the engines' maker (tools/dev/engines/works.py): sharpened stakes, or a barricade of trunks, wheels, a cart and barrels. Each length is cut in
## two pieces sorted at their own foot, so men stand before and behind it; the shadows lie on the ground. What a length shows is its kind: &"stakes", &"stakes_broken", &"bar_half" (going up), &"bar",
## &"bar_hurt", &"bar_down" (a heap, flat under everyone), &"" (nothing). Drawing only.

const LENGTH := 3.3 / 4.57  # units a length covers
const NEAR := 2.0  # px its near side lies before its middle line
const TURNS: Array[int] = [1, 0, 3, 2, 0, 1, 3, 2]  # the looks a barricade takes along its row

var kinds: Array[StringName] = []
var alphas: Array[float] = []
var _at := PackedVector2Array()
var _first := 0
var _pieces: Array[Piece] = []
var _shade: Shade


class Piece extends Node2D:
	var row: WarWorkRow
	var i := 0
	var left := false

	func _draw() -> void:
		var f := row.frame(i, "")
		if f.is_empty():
			return
		var a := maxf(float(f[4]), -4096.0 if left else 0.0)
		var b := minf(float(f[4]) + float(f[2]), 0.0 if left else 4096.0)
		if b > a:
			var size := Vector2(b - a, f[3])
			draw_texture_rect_region(WarEngineArt.works().tex, Rect2(row._at[i] + Vector2(a, f[5]) - position, size), Rect2(Vector2(float(f[0]) + a - float(f[4]), f[1]), size), Color(1, 1, 1, row.alphas[i]), false, false)


class Shade extends Node2D:
	var row: WarWorkRow

	func _draw() -> void:
		var dark := WarEngineBody.SHADE_NIGHT if TownLook.active == Town.Look.NIGHT else WarEngineBody.SHADE
		for i in row.kinds.size():
			var f := row.frame(i, "_shadow")
			if not f.is_empty():
				draw_texture_rect_region(WarEngineArt.works().tex, Rect2(row._at[i] + Vector2(f[4], f[5]), Vector2(f[2], f[3])), Rect2(f[0], f[1], f[2], f[3]), Color(1, 1, 1, dark * row.alphas[i]), false, false)


## A row of `n` lengths (0: as many as fit) from `a` to `b` (ground). `first`: where in TURNS it begins, so rows side by side differ.
func setup(a: Vector2, b: Vector2, n := 0, first := 0) -> WarWorkRow:
	name = "WorkRow"
	y_sort_enabled = true
	_first = first
	if n <= 0:
		n = maxi(roundi(a.distance_to(b) / LENGTH), 1)
	_shade = Shade.new()
	_shade.row = self
	_shade.z_as_relative = false
	_shade.z_index = WarEngineBody.SHADE_Z
	add_child(_shade)
	for i in n:
		_at.append(Iso.ground_to_screen(a.lerp(b, (float(i) + 0.5) / float(n))).round())
		kinds.append(&"")
		alphas.append(1.0)
		for left: bool in [true, false]:
			var p := Piece.new()
			p.row = self
			p.i = i
			p.left = left
			p.position = _at[i] + (Vector2(-6.0, 3.0 + NEAR) if left else Vector2(6.0, -3.0 + NEAR))
			_pieces.append(p)
			add_child(p)
	return self


## What length `i` shows; `alpha` under 1 for one still going up.
func put(i: int, kind: StringName, alpha := 1.0) -> void:
	if kinds[i] == kind and alphas[i] == alpha:
		return
	kinds[i] = kind
	alphas[i] = alpha
	for p in _pieces:
		if p.i == i:
			var flat := kind == &"bar_down"
			p.z_as_relative = not flat
			p.z_index = WarEngineBody.SHADE_Z + 1 if flat else 0
			p.queue_redraw()
	_shade.queue_redraw()


func put_all(kind: StringName) -> WarWorkRow:
	for i in kinds.size():
		put(i, kind)
	return self


## The sheet rect and place of length `i`'s picture (`of` "_shadow": its shadow's); [] when it shows nothing.
func frame(i: int, of: String) -> Array:
	if kinds[i] == &"":
		return []
	var list: Array = WarEngineArt.works().frames[String(kinds[i]) + of]
	return list[(TURNS[posmod(i + _first, TURNS.size())] if list.size() > 3 else i + _first) % list.size()]
