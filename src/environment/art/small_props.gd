class_name SmallProps
extends RefCounted
## The town's small code-drawn things in the style of its sprites (2026-12-28): a dark outline, light from the upper left and
## two or three tones, where they were flat shapes before. The street lamp's and house lantern's posts (TownLookDecor), the
## rope across a cordoned road (CordonDuty), the washing on a line (HouseDayLife) and loose stones (Structure's rubble,
## PileManager's piles). Each is drawn here as rows of letters, one letter a pixel, painted once into a texture.

const OUTLINE := Color("2a1c14")
## Loose stone: the outline, and how far its lit top is lighter and its foot darker than the stone's own colour.
const STONE_EDGE := 0.55
const STONE_LIT := 0.16
const STONE_FOOT := 0.24

## A street lamp: o outline, L and D wood in light and shade, i, I and x iron lit, plain and shaded, H and S the pane's top and
## pane, s and g the foot stone in light and shade. Its pane and frame lie on TownLookDecor.SPRITES' glass.
const LAMP := [
	"ooooooooo..",
	"oLLLLLLLLo.",
	"oLDDDDDDDo.",
	"oLDLDo.I...",
	"oLDLo.oIo..",
	"oLDo.oiIIo.",
	"oLDo.oIIIo.",
	"oLDo.oiHxo.",
	"oLDo.oiSxo.",
	"oLDo.oIIIo.",
	"oLDo..ooo..",
	"oLDo.......",
	"oLDo.......",
	"oDDo.......",
	"oLDo.......",
	"oLDo.......",
	"oLDo.......",
	"oLLo.......",
	"oLDo.......",
	"oLDo.......",
	"ossgo......",
	"osggo......",
	".ooo.......",
]
const LANTERN := [
	"oooooooo.",
	"oLLLLLLLo",
	"oLDDDDDDo",
	"oLDLo.I..",
	"oLDooiIIo",
	"oLDooIIIo",
	"oLDooiHxo",
	"oLDooIIIo",
	"oLDo.ooo.",
	"oLDo.....",
	"oDDo.....",
	"oLDo.....",
	"oLDo.....",
	"ossgo....",
	"osggo....",
	".ooo.....",
]

## The washing: w the cloth, l its lit fold, d its shaded fold, k its edge (all times the cloth's colour), p a wooden peg.
const SHIRT := [
	"..p...p..",
	".kwkkkwk.",
	"kwlwwwwdk",
	"kwlwwwwdk",
	"kkkwlwdkk",
	"..kwlwdk.",
	"..kwlwdk.",
	"..kwwwdk.",
	"..kkkkkk.",
]
const HOSE := [
	".p...p.",
	"kwwwwdk",
	"kwlwwdk",
	"kwlkwdk",
	"kwlkwdk",
	"kwdkwdk",
	"kwdkwdk",
	"kwkkwkk",
	".k..k..",
]
const SHEET := [
	"p.......p",
	"kwwwwwwwk",
	"kwlwdwlwk",
	"kwlwdwlwk",
	"kwlwdwlwk",
	"kwlwdwldk",
	"kwwwdwldk",
	"kkwwwwwkk",
	"..kkkkk..",
]
const WASHING := [SHIRT, HOSE, SHEET]
const WASH_CELL := 12
## The clothes' colours: undyed linen (twice, the commonest), woad blue, madder red, weld yellow, walnut brown.
const WASH_COLOURS := [Color("e6d9ba"), Color("d8c8a4"), Color("6f86ad"), Color("b0614c"), Color("c8a455"), Color("94704e")]

## The rope of a cordon: two pointed stakes, hemp sagging between them, a strip of red cloth every RAG_STEP px.
const STAKE_H := 9.0
const ROPE_TIE := 7.0
const ROPE_SAG := 3.0
const ROPE_LIT := Color("ecd6a0")
const ROPE_DARK := Color("4a3220")
const RAG_STEP := 11
const RAG := Color("b8452f")
const RAG_DARK := Color("7e2c20")
## A window box's leaves and its flowers (geraniums, marigolds, daisies, bellflowers).
const LEAVES := [Color("4f6b2c"), Color("38502a")]
const BUDS := [Color("c8503f"), Color("dca640"), Color("e9e0cf"), Color("8a6aa8")]
const STAKE_LIT := Color("a06a38")
const STAKE_DARK := Color("65401f")

## The painted washing (tools/dev/make_town_life.py): one piece a cell, in greys for the clothes' colours, in finer pixels, and how wide and high each is.
const WASH_ART := "res://assets/pixellab/town_life/washing.png"
const WASH_FINE := 0.75

static var _washing: ImageTexture
static var _wash_art: Texture2D
static var _wash_sizes: Array[Vector2] = []
static var _wash_cell := 0


## Paints `rows` into `img` with its top left at `at`; a letter without a colour (".") stays clear.
static func paint(img: Image, at: Vector2i, rows: Array, colours: Dictionary) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if colours.has(row[x]):
				img.set_pixel(at.x + x, at.y + y, colours[row[x]])


static func washing() -> ImageTexture:
	if _washing == null:
		var img := Image.create(WASH_CELL * WASHING.size(), WASH_CELL, false, Image.FORMAT_RGBA8)
		for i in WASHING.size():
			paint(img, Vector2i(i * WASH_CELL, 0), WASHING[i], {"w": Color(0.9, 0.9, 0.9), "l": Color.WHITE,
				"d": Color(0.68, 0.66, 0.7), "k": Color(0.3, 0.25, 0.25), "p": Color(0.55, 0.42, 0.3)})
		_washing = ImageTexture.create_from_image(img)
	return _washing


## How many kinds of things hang on a line: the painted ones, or, without them, the three of WASHING.
static func wash_kinds() -> int:
	if _wash_art == null and ResourceLoader.exists(WASH_ART):
		_wash_art = load(WASH_ART)
		var about: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(WASH_ART.get_base_dir() + "/manifest.json")) as Dictionary).washing
		_wash_cell = int(about.cell)
		_wash_sizes.clear()
		for k: String in about.pieces:
			_wash_sizes.append(Vector2(about.pieces[k][0], about.pieces[k][1]))
	return _wash_sizes.size() if _wash_art != null else WASHING.size()


## Piece `kind` of the washing in `colour`, pegged to the line at `at`. In the wind its lower half swings `swing` px.
static func draw_washing(ci: CanvasItem, kind: int, at: Vector2, colour: Color, swing: float) -> void:
	if wash_kinds() != WASHING.size():
		var size: Vector2 = _wash_sizes[kind]
		var up := ceilf(size.y * 0.45)
		var from := Vector2(kind * _wash_cell, 0.0)
		var pin := (at - Vector2(floorf(size.x * 0.5) * WASH_FINE, 1.0)).round()
		ci.draw_texture_rect_region(_wash_art, Rect2(pin, Vector2(size.x, up) * WASH_FINE), Rect2(from, Vector2(size.x, up)), colour)
		var rest := Vector2(size.x, size.y - up)
		ci.draw_texture_rect_region(_wash_art, Rect2(pin + Vector2(snappedf(swing, WASH_FINE), up * WASH_FINE), rest * WASH_FINE), Rect2(from + Vector2(0.0, up), rest), colour)
		return
	var rows: Array = WASHING[kind]
	var wide := float((rows[0] as String).length())
	var top := (at - Vector2(floorf(wide * 0.5), 1.0)).round()
	var half := 5.0
	var src := Vector2(kind * WASH_CELL, 0.0)
	ci.draw_texture_rect_region(washing(), Rect2(top, Vector2(wide, half)), Rect2(src, Vector2(wide, half)), colour)
	var low := Vector2(wide, rows.size() - half)
	ci.draw_texture_rect_region(washing(), Rect2(top + Vector2(roundf(swing), half), low),
		Rect2(src + Vector2(0.0, half), low), colour)


## A stake at each end (`a`, `b`: ground points on screen) and the rope between them, one art pixel a column.
static func draw_barrier(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	if a.x > b.x:
		var swap := a
		a = b
		b = swap
	a = a.round()
	b = b.round()
	var wide := int(b.x - a.x)
	for i in range(2, wide - 1):
		var k := float(i) / wide
		var y := roundf(lerpf(a.y, b.y, k) - ROPE_TIE + ROPE_SAG * 4.0 * k * (1.0 - k))
		ci.draw_rect(Rect2(a.x + i, y, 1.0, 1.0), ROPE_LIT if i % 3 != 0 else ROPE_LIT.darkened(0.25))
		ci.draw_rect(Rect2(a.x + i, y + 1.0, 1.0, 1.0), ROPE_DARK)
		if i % RAG_STEP == RAG_STEP / 2 and i < wide - 3:
			ci.draw_rect(Rect2(a.x + i, y, 2.0, 4.0), RAG)
			ci.draw_rect(Rect2(a.x + i + 1.0, y + 1.0, 1.0, 4.0), RAG_DARK)
	for at: Vector2 in [a, b]:
		_stake(ci, at)


## A window box on a wall, its middle at `at`, leaning with the wall (`lean` px down a px): leaves over a wooden box and three flowers, each
## a px higher while it nods (`nods` 1). One draw call.
static func draw_window_box(ci: CanvasItem, at: Vector2, lean: float, buds: Array[Color], nods: Array[int]) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var line := func(x: int, up: int, tall: int, c: Color) -> void:
		var y := at.y + floorf(lean * x) - up
		pts.append_array([Vector2(at.x + x + 0.5, y), Vector2(at.x + x + 0.5, y + tall)])
		cols.append(c)
	for x in range(-5, 6):
		line.call(x, 0, 4, OUTLINE)
		if absi(x) < 5:
			line.call(x, 0, 1, STAKE_LIT)
			line.call(x, -1, 2, STAKE_DARK)
			var tall := 1 + (x * x * 7 + int(at.x)) % 3
			line.call(x, tall, tall, LEAVES[(x + 5) % 2])
	for i in buds.size():
		line.call(-3 + 3 * i, 3 + nods[i], 2, buds[i])
	ci.draw_multiline_colors(pts, cols, 1.0)


## A pointed stake standing at `at`, the rope's turns round it near its top. Plain rects: the ground drawer smooths textures.
static func _stake(ci: CanvasItem, at: Vector2) -> void:
	ci.draw_rect(Rect2(at + Vector2(-2.0, -STAKE_H), Vector2(4.0, STAKE_H)), OUTLINE)
	ci.draw_rect(Rect2(at + Vector2(-1.0, -STAKE_H - 1.0), Vector2(2.0, STAKE_H + 2.0)), OUTLINE)
	ci.draw_rect(Rect2(at + Vector2(-1.0, -STAKE_H), Vector2(1.0, STAKE_H)), STAKE_LIT)
	ci.draw_rect(Rect2(at + Vector2(0.0, -STAKE_H), Vector2(1.0, STAKE_H)), STAKE_DARK)
	ci.draw_rect(Rect2(at + Vector2(-2.0, -ROPE_TIE), Vector2(4.0, 2.0)), ROPE_DARK)
	ci.draw_rect(Rect2(at + Vector2(-1.0, -ROPE_TIE), Vector2(2.0, 1.0)), ROPE_LIT)


## The three layers of a loose stone from its flat shape `p` and colour `c`, back to front, each [shape, colour]: its dark
## edge and foot, its body, and its lit top (toward the light, up and left).
static func stone_layers(p: PackedVector2Array, c: Color) -> Array:
	var mid := Vector2.ZERO
	for v in p:
		mid += v
	mid /= p.size()
	return [[_about(p, mid, 1.25, Vector2(0.0, 0.2)), c.darkened(STONE_EDGE)],
		[_about(p, mid, 0.86, Vector2.ZERO), c.darkened(STONE_FOOT)],
		[_about(p, mid, 0.5, Vector2(-0.3, -0.5)), c.lightened(STONE_LIT)]]


static func _about(p: PackedVector2Array, mid: Vector2, k: float, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(mid + (v - mid) * k + by)
	return out
