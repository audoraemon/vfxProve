class_name TalkMarks
extends RefCounted
## Town Talk's marks: the small speech box over a talking group, with a picture of what they talk about, in the colour of
## their mood. All of them sit in one texture made here, once, from the pictures written below, so that every mark (and
## every bubble's flat box, from the white pixel beside them) is drawn in one batch.

## One mark's picture in the atlas. The tip of its tail is the middle of its bottom row.
const CELL := Vector2i(15, 16)
## Where the atlas holds plain white, for boxes of any colour: right of the last picture, so it moves with their number.
const WHITE := Rect2(271, 1, 1, 1)

const _BOX_LEFT := 1
const _BOX_WIDE := 13
## A box of the dots' height, and of a picture's.
const _LOW := 7
const _HIGH := 11
const _TAIL := 3

## The moods, in the order of the atlas's rows (TalkLayer.FILL holds their colours).
const MOODS: Array[StringName] = [&"daily", &"worry", &"fear", &"faith", &"sorrow", &"anger", &"law"]
## Each mark: [its colour, its picture's rows], in the order of the atlas's columns. On a red box every picture is drawn
## in the dark ink, for it would not be read in its own colour. A "#" is the picture's colour, an "x" the dark ink.
const PICTURES := {
	&"dots": [Color8(26, 20, 32), ["##.##.##", "##.##.##"]],
	&"lightning": [Color8(44, 72, 140), ["....##.", "...##..", "..##...", ".#####.", "...##..", "..##...", ".##....", "##....."]],
	&"fire": [Color8(168, 48, 20), ["...#...", "...##..", "..###..", ".####.#", ".######", "#######", "##.#.##", ".#...#."]],
	&"wind": [Color8(62, 70, 96), ["...###...", ".....##..", "######...", ".........", "########.", "........#", ".####..#.", "....##.. "]],
	&"water": [Color8(36, 84, 150), ["...#...", "...#...", "..###..", ".#####.", "##.####", "##.####", "#..####", ".#####."]],
	&"crack": [Color8(88, 48, 28), ["####.####", "####.####", "###..####", "####..###", "#####..##", "####..###", "###..####", "####.####"]],
	&"sick": [Color8(40, 100, 40), ["...##....", ".######..", "########.", "#.##.####", "#########", ".#######.", "..#..#...", ".....#..#"]],
	&"skull": [Color8(26, 20, 32), [".#####.", "#######", "#..#..#", "#..#..#", "###.###", ".#####.", ".#.#.#."]],
	&"eye": [Color8(88, 40, 136), ["...###...", ".##...##.", "#..##...#", "#..##...#", ".##...##.", "...###..."]],
	&"bell": [Color8(110, 64, 16), ["...#...", "..###..", ".#####.", ".#####.", ".#####.", "#######", ".......", "...#..."]],
	&"sword": [Color8(26, 20, 32), ["....#....", "...#.#...", "...#.#...", "...#.#...", "...#.#...", ".#######.", "....#....", "....#....", "...###..."]],
	&"sun": [Color8(150, 70, 14), ["#...#...#", ".#.....#.", "...###...", "#.#####.#", ".#######.", ".........", "#########"]],
	&"candle": [Color8(88, 40, 136), ["...#...", "..###..", "..###..", "...#...", ".......", "..###..", "..###..", "..###..", "..###.."]],
	# A weeping face: the brows raised in the middle, the eyes shut, a tear under one.
	&"tear": [Color8(28, 84, 190), ["..xx...xx..", "xx.......xx", "...........", ".xxx...xxx.", "..#........", "..#........", ".###.......",
		"#####......", ".###......."]],
	# A frowning face: the brows down to the middle, the mouth turned down.
	&"angry": [Color8(128, 16, 12), ["##.......##", ".###...###.", "...##.##...", "..##...##..", "..##...##..", "...........", "...#####...",
		"..##...##..", "..#.....#.."]],
	# The judge's hammer, tilted to strike, its block below.
	&"gavel": [Color8(104, 56, 20), [".....##....", "....####...", "...#####...", "..#####....", ".####.##...", "..##...##..", "........##.",
		".........##", "######....."]],
	# Two hands pressed together, fingers up, the cuffs below: the hands pale, so the line between them shows.
	&"pray": [Color8(244, 196, 150), [".....x.....", "....x#x....", "...x#x#x...", "...x#x#x...", "..x##x##x..", "..x##x##x..", ".x#x#x#x#x.",
		".xxxxxxxxx.", ".xxx...xxx."]],
	# An open hand, held out.
	&"thanks": [Color8(76, 28, 128), ["....#.#....", "..#.#.#.#..", "..#.#.#.#..", "..#.#.#.#..", "..#######..", "#.#######..", "##.######..",
		".########..", "...#####..."]],
}

static var _image: Image
static var _atlas: Texture2D


static func image() -> Image:
	if _image == null:
		_image = _draw_all()
	return _image


static func atlas() -> Texture2D:
	if _atlas == null:
		_atlas = ImageTexture.create_from_image(image())
	return _atlas


## Where `mark` in `mood` stands in the atlas; the dots for a mark or a mood it does not know.
static func region(mark: StringName, mood: StringName) -> Rect2:
	var column := maxi(PICTURES.keys().find(mark), 0)
	var row := maxi(MOODS.find(mood), 0)
	return Rect2(Vector2(column * CELL.x, row * CELL.y), Vector2(CELL))


static func _draw_all() -> Image:
	var out := Image.create_empty(PICTURES.size() * CELL.x + 3, MOODS.size() * CELL.y, false, Image.FORMAT_RGBA8)
	out.fill_rect(Rect2i(Vector2i(WHITE.position) - Vector2i.ONE, Vector2i(3, 3)), Color.WHITE)
	for mark: StringName in PICTURES:
		for mood: StringName in MOODS:
			_draw_one(out, Vector2i(region(mark, mood).position), mark, mood)
	return out


## One cell: the box with its cut corners and stepped tail, a one-pixel dark edge round it, and the picture in its middle.
static func _draw_one(out: Image, at: Vector2i, mark: StringName, mood: StringName) -> void:
	var high := _LOW if mark == &"dots" else _HIGH
	var top := CELL.y - 1 - _TAIL - high
	var cells := {}
	for y in range(top, top + high):
		for x in range(_BOX_LEFT, _BOX_LEFT + _BOX_WIDE):
			var corner := (y == top or y == top + high - 1) and (x == _BOX_LEFT or x == _BOX_LEFT + _BOX_WIDE - 1)
			if not corner:
				cells[Vector2i(x, y)] = true
	for i in _TAIL:
		var half := _TAIL - 1 - i
		for x in range(CELL.x / 2 - half, CELL.x / 2 + half + 1):
			cells[Vector2i(x, top + high + i)] = true
	var inside := Rect2i(Vector2i.ZERO, CELL)
	for c: Vector2i in cells:
		for dx in range(-1, 2):
			for dy in range(-1, 2):
				var q := c + Vector2i(dx, dy)
				if not cells.has(q) and inside.has_point(q):
					out.set_pixelv(at + q, TalkLayer.INK)
	for c: Vector2i in cells:
		out.set_pixelv(at + c, TalkLayer.FILL[mood])
	var picture: Array = PICTURES[mark]
	var colour: Color = TalkLayer.INK if mood == &"fear" else picture[0]
	var rows: Array = picture[1]
	var wide := 0
	for row: String in rows:
		wide = maxi(wide, row.length())
	var from := Vector2i(CELL.x / 2 - wide / 2, top + (high - rows.size()) / 2)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != ".":
				out.set_pixelv(at + from + Vector2i(x, y), colour if row[x] == "#" else TalkLayer.INK)
