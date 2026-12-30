class_name FireArt
extends RefCounted
## The sheet fire is drawn from (tools/dev/fx_sheets/fire.py): blasts that burn, cool to smoke and tear apart, flames that lick, and the soot a
## blast leaves. One sheet, so everything on one canvas item is one draw call. Whole art pixels: draw at a rounded place, never scaled.

const SHEET := "res://assets/fx/fire.png"
const PLACES := "res://assets/fx/fire.json"

static var sheet: Texture2D
static var blast_fps := 15.0
static var flame_frames := 10
## By kind ("blasts", "flames", "soots"): the sizes the sheet has, and for each size its shapes, each the list of its frames
## (where in the sheet, and where from the foot).
static var _sizes := {}
static var _shapes := {}


static func ready() -> bool:
	if sheet == null:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
		blast_fps = d.blast_fps
		flame_frames = int(d.flame_frames)
		for kind: String in ["blasts", "flames", "soots"]:
			var sizes := PackedInt32Array()
			var rows := []
			for row: Dictionary in d[kind]:
				sizes.append(int(row.size))
				var shapes := []
				for shape: Array in row.shapes:
					var frames: Array[PackedVector2Array] = []
					for c: Array in shape:
						frames.append(PackedVector2Array([Vector2(c[0], c[1]), Vector2(c[2], c[3]), Vector2(c[4], c[5])]))
					shapes.append(frames)
				rows.append(shapes)
			_sizes[kind] = sizes
			_shapes[kind] = rows
		sheet = load(SHEET)
	return sheet != null


## The frames of the picture of `kind` nearest to `size` px; `pick` (0-1) chooses its shape.
static func frames_of(kind: String, size: float, pick: float) -> Array[PackedVector2Array]:
	ready()
	var sizes: PackedInt32Array = _sizes[kind]
	var best := 0
	for i in sizes.size():
		if absf(sizes[i] - size) < absf(sizes[best] - size):
			best = i
	var shapes: Array = _shapes[kind][best]
	return shapes[mini(int(pick * shapes.size()), shapes.size() - 1)]


## Frame `cell` with its foot at `at` on `ci`.
static func draw(ci: CanvasItem, cell: PackedVector2Array, at: Vector2, col := Color.WHITE) -> void:
	ci.draw_texture_rect_region(sheet, Rect2(at + cell[2], cell[1]), Rect2(cell[0], cell[1]), col)
