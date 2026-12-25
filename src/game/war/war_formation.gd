class_name WarFormation
extends RefCounted
const BenchProf := preload("res://src/core/bench_prof.gd")
## The slot grids of the War Field's squads (Crusade War polish round, lane F): where figure `k` of a squad of `n` stands, in the squad's own frame
## (x across the front, to the squad's right; y back from the front rank), front rank first and centre-out within a rank, so a squad that loses
## figures dresses by taking the first `alive` slots: the rear ranks step up and fill the front. Pure and static: no node, no RNG.
##
## Shapes: a LINE is `ranks` deep (pikes deep, footmen three ranks, archers one loose rank, our spears a two-rank shieldwall); a COLUMN is
## `files` abreast on the march, as deep as it needs; a WEDGE is the knights' arrowhead, one at the point and one more each rank.

enum Shape { LINE, COLUMN, WEDGE }

## unit id (WarUnits) -> {ranks, files, gap_x, gap_y, wedge, all}: `ranks` of a LINE, `files` of a COLUMN, the spacing across and back,
## `wedge` for the arrowhead, and `all` for a squad whose every figure fights (a loose mob, a shooting line) instead of the front ranks only.
const STYLES := {
	"H1": {"ranks": 3, "files": 3, "gap_x": 0.85, "gap_y": 0.85},
	"H2": {"ranks": 4, "files": 3, "gap_x": 0.8, "gap_y": 0.8, "engage": 2},
	"H3": {"ranks": 2, "files": 3, "gap_x": 1.3, "gap_y": 1.0},
	"H4": {"wedge": true, "files": 3, "gap_x": 1.2, "gap_y": 1.1, "engage": 2},
	"H10": {"wedge": true, "files": 3, "gap_x": 1.2, "gap_y": 1.1, "engage": 2},
	"H5": {"ranks": 2, "files": 4, "gap_x": 1.15, "gap_y": 1.0, "all": true},
	"H8": {"ranks": 2, "files": 3, "gap_x": 0.9, "gap_y": 0.9},
	"F1": {"ranks": 2, "files": 3, "gap_x": 0.7, "gap_y": 0.8, "engage": 2},
	"F2": {"ranks": 1, "files": 3, "gap_x": 1.3, "gap_y": 1.0, "all": true},
	"F3": {"ranks": 2, "files": 4, "gap_x": 1.15, "gap_y": 1.0, "all": true},
	"F4": {"ranks": 1, "files": 3, "gap_x": 0.75, "gap_y": 0.8},
}
## A battalion's block stands close, one solid rectangle (Crusade War 2 round 2): the gaps across the files and back between the ranks, the same for every unit,
## about 1.3 and 1.7 body widths (a body is 0.35 of a ground unit), in a line and in a column alike.
const BLOCK_GAP_X := 0.45
const BLOCK_GAP_Y := 0.6
const DEFAULT_STYLE := {"ranks": 2, "files": 3, "gap_x": 0.9, "gap_y": 0.9}
## A long single rank of a loose unit folds into two ranks past this many figures.
const LOOSE_FOLD := 10
## The old spacing a squad's spread (the foe scan's radius) is sized with.
const GAP_SPREAD := 0.7
## The walk clock's stagger (seconds): each rank steps a little after the one before it, each file a little after its neighbour.
const STAGGER_RANK := 0.19
const STAGGER_FILE := 0.04


static func style(unit: String) -> Dictionary:
	return STYLES.get(unit, DEFAULT_STYLE)


## The shape a squad of `unit` takes in a battle line or in a column: a wedge unit is a wedge in both.
static func shape_for(unit: String, column: bool) -> int:
	if bool(style(unit).get("wedge", false)):
		return Shape.WEDGE
	return Shape.COLUMN if column else Shape.LINE


## How many ranks a LINE of `n` figures of `unit` stands.
static func ranks_of(unit: String, n: int) -> int:
	var st := style(unit)
	var r := int(st.get("ranks", 2))
	if r == 1 and n > LOOSE_FOLD:
		r = 2
	return clampi(r, 1, maxi(n, 1))


## The `n` slots of `shape` for `unit`: (x across, y back), front rank first, centre-out within each rank.
static func slots(unit: String, shape: int, n: int, block := false, max_cols := 0) -> PackedVector2Array:
	var t__ := BenchProf.begin()
	var r__: PackedVector2Array = slots__raw(unit, shape, n, block, max_cols)
	BenchProf.add(&"fm:slots", t__)
	return r__


static func slots__raw(unit: String, shape: int, n: int, block := false, max_cols := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	if n <= 0:
		return out
	var st := style(unit)
	var gx := float(st.gap_x)
	var gy := float(st.gap_y)
	if block:
		gx = BLOCK_GAP_X
		gy = BLOCK_GAP_Y
	if shape == Shape.WEDGE:
		var placed := 0
		var row := 0
		while placed < n:
			var width := row + 1
			var in_row := mini(width, n - placed)
			var rank_slots := _centre_out(width)
			for j in in_row:
				out.append(Vector2((float(rank_slots[j]) - float(width - 1) * 0.5) * gx, float(row) * gy))
			placed += in_row
			row += 1
		return out
	var cols: int
	if shape == Shape.COLUMN:
		cols = mini(int(st.get("files", 3)), n)
		if not block:
			gx *= 0.9
			gy *= 1.1
	else:
		cols = ceili(float(n) / float(ranks_of(unit, n)))
	if max_cols > 0:
		cols = clampi(cols, 1, max_cols)  # (CW4 B3: a column on a bridge keeps to the deck: fewer files, more ranks)
	var placed2 := 0
	var rank := 0
	var order := _centre_out(cols)
	while placed2 < n:
		var in_rank := mini(cols, n - placed2)
		for j in in_rank:
			out.append(Vector2((float(order[j]) - float(cols - 1) * 0.5) * gx, float(rank) * gy))
		placed2 += in_rank
		rank += 1
	return out


## The slots of the `extra` ranks (Crusade War 4, the Great Host) that stand behind a front of `front_n` fighters of `shape`: slot `j` stands at file `j % files` (the fill order of the
## front's own rank, so it is the file of front slot `j % files`), row `rows_front + j / files`, with the front template's gaps and block. A LINE and a COLUMN continue the front's files and rows; the WEDGE's
## back rows are as wide as its last row (so they are a block behind the point). With no front (a rank-only host) the files are the style's (a loose line folds as `ranks_of` does).
## Returns (x across, y back) as `slots` does; the ranks behind a front rank-by-rank, front rank of the extras first.
static func depth_slots(unit: String, shape: int, front_n: int, extra: int, block := false, max_cols := 0) -> Array[Vector2]:
	var t__ := BenchProf.begin()
	var r__: Array[Vector2] = depth_slots__raw(unit, shape, front_n, extra, block, max_cols)
	BenchProf.add(&"fm:depth_slots", t__)
	return r__


static func depth_slots__raw(unit: String, shape: int, front_n: int, extra: int, block := false, max_cols := 0) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if extra <= 0:
		return out
	var st := style(unit)
	var gx := float(st.gap_x)
	var gy := float(st.gap_y)
	if block:
		gx = BLOCK_GAP_X
		gy = BLOCK_GAP_Y
	if shape == Shape.COLUMN and not block:
		gx *= 0.9
		gy *= 1.1
	var dims := _depth_dims(unit, shape, front_n, extra, max_cols)
	var files := dims.x
	var rows_front := dims.y
	var order := _centre_out(files)
	for j in extra:
		var f := j % files
		out.append(Vector2((float(order[f]) - float(files - 1) * 0.5) * gx, float(rows_front + j / files) * gy))
	return out


## The grid of a company of our battle line (Crusade War 4, the Battle Line): `n` places in rows of `files`, at a block's gaps, each row filled from its middle outward. `seat0` places of the first row are
## another squad's (the veterans' in the centre company): the first place here is the one after them. (x across, y back from the squad's own first row.)
static func wide_slots(n: int, files: int, seat0 := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var across := maxi(files, 1)
	var order := _centre_out(across)
	for k in n:
		var seat := seat0 + k
		out.append(Vector2((float(order[seat % across]) - float(across - 1) * 0.5) * BLOCK_GAP_X, float(seat / across) * BLOCK_GAP_Y))
	return out


## The files of a row of ranks behind a front of `front_n` (what `depth_slots` uses; the ranks' `file_of` and `row_of` read them).
static func depth_files(unit: String, shape: int, front_n: int, extra: int, max_cols := 0) -> int:
	var t__ := BenchProf.begin()
	var r__: int = depth_files__raw(unit, shape, front_n, extra, max_cols)
	BenchProf.add(&"fm:depth_files", t__)
	return r__


static func depth_files__raw(unit: String, shape: int, front_n: int, extra: int, max_cols := 0) -> int:
	return _depth_dims(unit, shape, front_n, extra, max_cols).x


## (files across a row of ranks, rows the front itself fills); `max_cols` as in `slots` (a column on a bridge).
static func _depth_dims(unit: String, shape: int, front_n: int, extra: int, max_cols := 0) -> Vector2i:
	var st := style(unit)
	var files := 1
	var rows_front := 0
	if shape == Shape.WEDGE:
		var placed := 0
		while placed < front_n:
			rows_front += 1
			placed += rows_front
		files = maxi(rows_front, int(st.get("files", 3)))
		return Vector2i(files, rows_front)
	var n_basis := front_n if front_n > 0 else extra
	if shape == Shape.COLUMN:
		files = mini(int(st.get("files", 3)), maxi(n_basis, 1))
	else:
		files = maxi(ceili(float(n_basis) / float(ranks_of(unit, n_basis))), 1)
	if max_cols > 0:
		files = clampi(files, 1, max_cols)
	rows_front = ceili(float(front_n) / float(files)) if front_n > 0 else 0
	return Vector2i(files, rows_front)


## The size of `n` figures of `shape` with `extra` ranks behind them (`slots` and `depth_slots` together).
static func extent_ranked(unit: String, shape: int, n: int, extra: int, block := false, max_cols := 0) -> Vector2:
	var s := slots(unit, shape, n, block, max_cols)
	var d := depth_slots(unit, shape, n, extra, block, max_cols)
	if s.is_empty() and d.is_empty():
		return Vector2.ZERO
	var first := true
	var lo := Vector2.ZERO
	var hi := Vector2.ZERO
	for v in s:
		if first:
			lo = v
			hi = v
			first = false
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	for v in d:
		if first:
			lo = v
			hi = v
			first = false
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	return hi - lo


## The size (x across, y back) of the `n` slots of `shape` for `unit`: what a battalion needs to set whole grids side by side (a line) or end to end (a column).
static func extent(unit: String, shape: int, n: int, block := false, max_cols := 0) -> Vector2:
	var t__ := BenchProf.begin()
	var r__: Vector2 = extent__raw(unit, shape, n, block, max_cols)
	BenchProf.add(&"fm:extent", t__)
	return r__


static func extent__raw(unit: String, shape: int, n: int, block := false, max_cols := 0) -> Vector2:
	var s := slots(unit, shape, n, block, max_cols)
	if s.is_empty():
		return Vector2.ZERO
	var lo := s[0]
	var hi := s[0]
	for v in s:
		lo = Vector2(minf(lo.x, v.x), minf(lo.y, v.y))
		hi = Vector2(maxf(hi.x, v.x), maxf(hi.y, v.y))
	return hi - lo


## The columns 0..width-1 in the order a rank fills: the middle first, then alternately right and left.
static func _centre_out(width: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var mid := (width - 1) / 2
	out.append(mid)
	for d in range(1, width):
		if mid + d < width:
			out.append(mid + d)
		if mid - d >= 0:
			out.append(mid - d)
	out.resize(width)
	return out


## The rank (0 = the front) slot `k` of `shape` is in: the slot's back offset over the gap.
static func rank_of(unit: String, shape: int, n: int, k: int, block := false) -> int:
	var s := slots(unit, shape, n, block)
	if k < 0 or k >= s.size():
		return 0
	var gy := BLOCK_GAP_Y if block else float(style(unit).gap_y) * (1.1 if shape == Shape.COLUMN else 1.0)
	return roundi(s[k].y / gy)


## The file (0 = the squad's left, counting across its front) slot `k` of `shape` is in: the slot's across offset over the gap, from the leftmost. Crusade War 3 (CW3-5): the man behind a fallen
## front-rank man in the same file steps up first. A column and a line of the same squad have different files; a wedge has none worth the name (its rows are its ranks): the slot's offset rounded.
static func file_of(unit: String, shape: int, n: int, k: int, block := false) -> int:
	var f := files_of(unit, shape, n, block)
	return int(f[k]) if k >= 0 and k < f.size() else 0


## `file_of` for every slot of the shape at once (one `slots()` call).
static func files_of(unit: String, shape: int, n: int, block := false) -> PackedInt32Array:
	var out := PackedInt32Array()
	var s := slots(unit, shape, n, block)
	if s.is_empty():
		return out
	var gx := BLOCK_GAP_X if block else float(style(unit).gap_x)
	if shape == Shape.COLUMN and not block:
		gx *= 0.9
	var lo := s[0].x
	for v in s:
		lo = minf(lo, v.x)
	for v in s:
		out.append(roundi((v.x - lo) / gx))
	return out


## The rank (0 = the front) of every slot of the shape at once (one `slots()` call; `rank_of` for all).
static func ranks_of_slots(unit: String, shape: int, n: int, block := false) -> PackedInt32Array:
	var out := PackedInt32Array()
	var s := slots(unit, shape, n, block)
	var gy := BLOCK_GAP_Y if block else float(style(unit).gap_y) * (1.1 if shape == Shape.COLUMN else 1.0)
	for v in s:
		out.append(roundi(v.y / gy))
	return out


## The walk-clock offset (seconds) of the figure in slot `k`: the rank's stagger plus the file's.
static func stagger(unit: String, shape: int, n: int, k: int) -> float:
	var s := slots(unit, shape, n)
	if k < 0 or k >= s.size():
		return 0.0
	var st := style(unit)
	var rank := roundi(s[k].y / (float(st.gap_y) * (1.1 if shape == Shape.COLUMN else 1.0)))
	var file := roundi(s[k].x / float(st.gap_x) * 2.0)
	return float(rank) * STAGGER_RANK + float(posmod(file, 5)) * STAGGER_FILE
