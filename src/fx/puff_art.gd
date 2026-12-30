class_name PuffArt
extends RefCounted
## The sheet smoke, dust, flames and flying pieces are drawn from (tools/dev/fx_sheets/puffs.py): billows of round lobes lit from the upper left
## that fray into wisps as they age, tongues of flame, and stones, beams, tiles and shards that turn as they fly. The pictures are near grey; a
## particle's own colour tints them. One sheet, so a whole cloud is one draw call. `--puffs=off`: the plain discs and polygons of before.

enum Piece { STONE, BEAM, TILE, SHARD }
## A whole puff, a tongue of flame, or a puff's lit side alone.
enum Puff { WHOLE, FLAME, LIT }

const SHEET := "res://assets/fx/puffs.png"
const PLACES := "res://assets/fx/puffs.json"
## The sheet holds its tones at 0.8 so the brightest fit; this gives it back.
const GAIN := 1.25
## How far through its life a puff frays, breaks open and is only wisps.
const FRAYS := [0.42, 0.66, 0.85]

static var sheet: Texture2D
static var _on := -1
static var _radii: Array[int] = []
static var _variants := 4
static var _stages := 4
static var _sizes: Array[int] = []
static var _turns := 8
## For a radius (index) and a piece's size (index): the nearest one the sheet has.
static var _near_radius := PackedInt32Array()
static var _near_size := PackedInt32Array()
static var _puffs: Array[Vector3i] = []
static var _flames: Array[Vector3i] = []
static var _lit: Array[Vector3i] = []
static var _pieces: Array[Vector3i] = []


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--puffs=off" in OS.get_cmdline_user_args() or not _load() else 1
	return _on == 1


static func _load() -> bool:
	if not ResourceLoader.exists(SHEET) or not FileAccess.file_exists(PLACES):
		return false
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES))
	sheet = load(SHEET)
	_radii.assign(d.radii)
	_sizes.assign(d.sizes)
	_variants = int(d.variants)
	_stages = int(d.stages)
	_turns = int(d.turns)
	for pair in [[d.puffs, _puffs], [d.flames, _flames], [d.lit, _lit], [d.pieces, _pieces]]:
		for at: Array in pair[0]:
			(pair[1] as Array).append(Vector3i(int(at[0]), int(at[1]), int(at[2])))
	_near_radius = _nearest(_radii)
	_near_size = _nearest(_sizes)
	return true


static func _nearest(have: Array[int]) -> PackedInt32Array:
	var out := PackedInt32Array()
	for want in int(have[-1]) + 1:
		var best := 0
		for i in have.size():
			if absi(have[i] - want) < absi(have[best] - want):
				best = i
		out.append(best)
	return out


## Where the whole puffs lie, for a shader that picks its own (WarDust): for each radius its first cell's corner, the cell's side and the radius.
static func cells() -> PackedVector4Array:
	var out := PackedVector4Array()
	for i in _radii.size():
		out.append(Vector4(_puffs[i].x, _puffs[i].y, _puffs[i].z, _radii[i]))
	return out


## A puff of radius `r` px at `at` on `ci`: `pick` (0-1) chooses its shape, `k` (0-1) is how far through its life it is.
static func draw_puff(ci: CanvasItem, at: Vector2, r: float, pick: float, k: float, col: Color, what := Puff.WHOLE) -> void:
	var i := _near_radius[clampi(roundi(r), 0, _near_radius.size() - 1)]
	var stage := 0
	while stage < _stages - 1 and k >= FRAYS[stage]:
		stage += 1
	_draw(ci, (_flames if what == Puff.FLAME else (_lit if what == Puff.LIT else _puffs))[i], mini(int(pick * _variants), _variants - 1) * _stages + stage, at, col)


## A piece of `size` px (half its breadth); `turn` counts its quarter turns, any number.
static func draw_piece(ci: CanvasItem, kind: Piece, at: Vector2, size: float, turn: float, col: Color) -> void:
	var i := _near_size[clampi(roundi(size), 0, _near_size.size() - 1)]
	_draw(ci, _pieces[kind * _sizes.size() + i], posmod(floori(turn * 2.0), _turns), at, col)


static func _draw(ci: CanvasItem, cell: Vector3i, n: int, at: Vector2, col: Color) -> void:
	var wide := Vector2(cell.z, cell.z)
	ci.draw_texture_rect_region(sheet, Rect2(at - Vector2(cell.z >> 1, cell.z >> 1), wide),
		Rect2(Vector2(cell.x + n * (cell.z + 1), cell.y), wide), Color(col.r * GAIN, col.g * GAIN, col.b * GAIN, col.a))
