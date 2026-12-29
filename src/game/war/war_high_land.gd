class_name WarHighLand
extends RefCounted
## The land past the War Field's north edge (docs/superpowers/plans/2026-12-29-war-terrain-part2.md): it rises in five steps, two terraces held by dry
## stone walls west of the river and three faces of layered rock along the whole north, and the river falls over the rock three times. Pure data in
## ground units, the same every night. Looks only: nobody walks there, and inside the map nothing is raised.
##
## A step is a line y = front(i, x) and a height tall(i, x) in px: all ground north of the line stands that much higher. The terraces reach only to
## the first rock face, whose height is counted from the battlefield. war_land.gdshader draws it.

enum Face {WALL, ROCK}

const STEPS := 5
const FACES := [Face.WALL, Face.WALL, Face.ROCK, Face.ROCK, Face.ROCK]
## The steps are kept as a line of points this far apart, between these x.
const X_FROM := -68.0
const X_TO := 68.0
const X_STEP := 0.125
## The terraces' reach along x, and how high their walls stand.
const TERRACE := Vector2(-29.0, -14.9)
const WALL_TALL := 17.0
## Where a step has come to its end its line lies this far north: never drawn.
const NOWHERE := -400.0
## Each rock face's line, as points [x, y], bent softly between them, and its height.
const LINES := [
	[Vector2(-68, -26.8), Vector2(-46, -26.0), Vector2(-39, -25.5), Vector2(-33, -26.6), Vector2(-30.4, -30.6), Vector2(-24, -31.6), Vector2(-17, -31.0),
		Vector2(-14.6, -28.4), Vector2(-13.0, -27.2), Vector2(-8.0, -27.2), Vector2(-6.4, -26.0), Vector2(-1.5, -26.7), Vector2(2.5, -28.3), Vector2(6.0, -26.3),
		Vector2(11.5, -25.7), Vector2(15.5, -27.6), Vector2(21, -28.2), Vector2(25.5, -26.2), Vector2(32, -25.7), Vector2(39, -27.0), Vector2(68, -27.0)],
	[Vector2(-68, -30.6), Vector2(-48, -29.8), Vector2(-40, -30.6), Vector2(-34, -31.4), Vector2(-30, -34.6), Vector2(-24, -35.2), Vector2(-17.5, -34.2),
		Vector2(-14.0, -31.2), Vector2(-7.4, -31.2), Vector2(-4.0, -29.8), Vector2(1.0, -31.4), Vector2(5.0, -31.8), Vector2(9.0, -32.4), Vector2(14.0, -30.2),
		Vector2(20, -31.8), Vector2(28, -29.4), Vector2(36, -30.8), Vector2(68, -30.0)],
	[Vector2(-68, -34.6), Vector2(-50, -33.8), Vector2(-41, -34.8), Vector2(-33, -36.4), Vector2(-24, -38.8), Vector2(-15.0, -35.2), Vector2(-6.6, -35.2),
		Vector2(-1.0, -33.8), Vector2(4.0, -35.4), Vector2(9.0, -36.4), Vector2(17.0, -34.0), Vector2(27, -35.2), Vector2(38, -33.8), Vector2(68, -34.0)],
]
const TALLS := [52.0, 44.0, 40.0]
## The lowest rock face stands this much higher behind the terraces, whose steps cover its foot.
const OVER_TERRACES := 26.0
## How far a rock face's height and line wander, but not at the river.
const TALL_WANDER := 22.0
const LINE_WANDER := 1.1
## The river's bed is cut this deep into each step (px).
const BED := 6.0
## The highest any ground stands (px): how far the shader has to look.
const MOST := 210.0

static var _table: PackedVector2Array


## 1 beside the river, where the falls are, 0 away from it.
static func _by_river(x: float) -> float:
	var mid := WarField.STREAM_X + WarField.STREAM_W * 0.5
	return 1.0 - smoothstep(2.2, 5.0, absf(x - mid))


## The line of step `i` at `x`, and how much higher the ground stands north of it (px).
static func _step(i: int, x: float) -> Vector2:
	if i < 2:
		if x < TERRACE.x - float(i) * 1.2 or x > TERRACE.y - float(i) * 0.5:
			return Vector2(NOWHERE, 0.0)
		var y := (-25.0 if i == 0 else -28.0) + 0.16 * sin(x * 0.7 + float(i) * 2.0) + 0.10 * sin(x * 1.9)
		return Vector2(y, WALL_TALL)
	var line: Array = LINES[i - 2]
	var k := 0
	while k < line.size() - 2 and x > (line[k + 1] as Vector2).x:
		k += 1
	var a: Vector2 = line[k]
	var b: Vector2 = line[k + 1]
	var at := lerpf(a.y, b.y, smoothstep(0.0, 1.0, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0)))
	var free := 1.0 - _by_river(x)
	var wander := (TownFloor._noise(Vector2(x * 0.9, 20.0 + 9.0 * i)) - 0.5) * LINE_WANDER + (TownFloor._noise(Vector2(x * 3.1, 50.0 + 9.0 * i)) - 0.5) * 0.45
	var behind := smoothstep(TERRACE.x - 4.0, TERRACE.x + 1.0, x) * (1.0 - smoothstep(TERRACE.y - 4.0, TERRACE.y + 0.4, x)) if i == 2 else 0.0
	var tall: float = TALLS[i - 2] + OVER_TERRACES * behind + (TownFloor._noise(Vector2(x * 0.32, 80.0 + 9.0 * i)) - 0.5) * TALL_WANDER * free
	return Vector2(minf(at + wander * free, WarField.MAP.position.y - 0.7), roundf(tall))


## Every step's line and height, a point each X_STEP of x, step after step.
static func table() -> PackedVector2Array:
	if _table.is_empty():
		var n := _count()
		_table.resize(n * STEPS)
		for i in STEPS:
			for k in n:
				_table[i * n + k] = _step(i, X_FROM + float(k) * X_STEP)
	return _table


static func _count() -> int:
	return roundi((X_TO - X_FROM) / X_STEP) + 1


static func front(i: int, x: float) -> float:
	return table()[i * _count() + clampi(roundi((x - X_FROM) / X_STEP), 0, _count() - 1)].x


static func tall(i: int, x: float) -> float:
	return table()[i * _count() + clampi(roundi((x - X_FROM) / X_STEP), 0, _count() - 1)].y


## How many px higher than the battlefield the ground at `g` stands.
static func high(g: Vector2) -> float:
	if g.y > WarField.MAP.position.y:
		return 0.0
	var out := 0.0
	var on_rock := g.y < front(2, g.x)
	for i in range(2 if on_rock else 0, STEPS if on_rock else 2):
		if g.y < front(i, g.x):
			out += tall(i, g.x)
	return out


## How far `g` lies from the nearest step's line, looking north and south (ground units).
static func lip(g: Vector2) -> float:
	var out := INF
	for i in STEPS:
		out = minf(out, absf(g.y - front(i, g.x)))
	return out


## The table as a texture: a row for each step, red its line's y, green its height.
static func texture() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(_count(), STEPS, false, Image.FORMAT_RGF, table().to_byte_array()))


## The river's falls, from the lowest: {y (the face's line), foot, top (px over the battlefield: the water below it and above it)}.
static func falls() -> Array[Dictionary]:
	var x := WarField.STREAM_X + WarField.STREAM_W * 0.5
	var out: Array[Dictionary] = []
	var water := -WarLand.SINK
	var ground := 0.0
	for i in range(2, STEPS):
		ground += tall(i, x)
		out.append({"y": front(i, x), "foot": water, "top": ground - BED})
		water = ground - BED
	return out


## What grows on the terraces, on the ground's own names (WarFieldTerrain.T_*), 0 elsewhere: wheat and plough land below, the orchard's grass above.
static func crop(g: Vector2) -> int:
	if g.x < TERRACE.x + 0.5 or g.x > TERRACE.y - 1.0 or g.y > front(0, g.x) - 0.45 or g.y < front(2, g.x) + 0.5:
		return 0
	if g.y > front(1, g.x) + 0.55:
		return WarFieldTerrain.T_WHEAT if g.x < -21.6 else (WarFieldTerrain.T_PLOW if g.x > -21.0 else WarFieldTerrain.T_MEADOW)
	if g.y > front(1, g.x) - 0.45:
		return WarFieldTerrain.T_MEADOW
	return WarFieldTerrain.T_MEADOW if g.x < -20.6 else (WarFieldTerrain.T_WHEAT if g.x > -20.0 else WarFieldTerrain.T_MEADOW)
