class_name WarCurtain
extends RefCounted
## The besieged town's wall as the camera sees it, from the town's side (docs/superpowers/plans/2026-12-29-war-terrain-part3.md): its inner face with blind
## arches, the paved walk our archers stand on, the towers, the gatehouse and the stairs up to it. The pictures are tools/dev/landmarks/war_wall.py's.
## Looks only: what is solid is WarField.WALL, and where the men of the walk stand is WarWallWalk's. Those stand 72 px up at x 36.2 and 36.9, which on the
## screen is the same as WALK px up at x 35.3 and 36.0: on this wall's walk.

## The wall's face on the town's side (x); it is THICK deep to the west of it, and its walk lies WALK px up.
const FACE := WarTown.WALK_IN
const THICK := 1.3125
const WALK := 43.0
## A run of wall is this long (ground units), as the gatehouse is; the gate lies in the middle of the wall's way through y 0.
const LONG := 3.0
## The first of them is bare; at the foot of the others lie barrels, crates and a lean-to, which a tower or a stair would cut through.
const RUNS := ["curtain_run_a", "curtain_run_b", "curtain_run_c"]
## How far a tower stands out of the wall, and the towers' south corners (y). A tower hides the walk for a good unit north of it, so none stands
## where archers do (WarWallWalk: up to y 13 on both sides).
const PROUD := 0.1875
const TOWERS: Array[float] = [-22.625, -14.0, 15.0, 24.625]
## The stairs, STAIR long: [picture, y of their top]: where WarWallWalk.STAIRS brings the reserve up (the one by the north side of the gate is inside the gatehouse).
const STAIRS: Array[Array] = [["curtain_stair_n", -12.0], ["curtain_stair_n", 2.375], ["curtain_stair_s", 12.0]]
const STAIR := 1.6
## How far they stand out of the wall into the town.
const STAIR_OUT := 0.6
## How far south the wall runs: past what the camera can show.
const SOUTH := 33.0


## The runs on both sides of the gate: drawn with it, under the men and the ram before it, so that the blows on the gate are seen.
static func beside_gate() -> Array[Array]:
	return [[_run(-LONG * 0.5), _at(FACE, -LONG * 0.5)], [_run(LONG * 1.5), _at(FACE, LONG * 1.5)]]


## The rest of the wall, back to front: [picture, screen point of its anchor].
static func pieces() -> Array[Array]:
	var out: Array[Array] = []
	var y := -LONG * 1.5
	while y - LONG > TOWERS[0] - 0.5:
		out.push_front([_run(y), _at(FACE, y)])
		y -= LONG
	y = LONG * 2.5
	while y < SOUTH + LONG:
		out.append([_run(y), _at(FACE, y)])
		y += LONG
	for s: Array in STAIRS:
		out.append([s[0], _at(FACE, s[1])])
	for t in TOWERS:
		out.append(["curtain_tower" if t > TOWERS[0] else "curtain_tower_corner", _at(FACE + PROUD, t)])
	out.append(["curtain_run_x_w", _at(FACE + LONG, TOWERS[0])])  # (it carries the corner tower's shadow)
	return out


## The rest of the town's north wall, to the east, as the ground's pieces (WarCountry's): nobody stands near it.
static func north() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var x := FACE + 2.0 * LONG
	while x < WarFieldFloor.area().end.x + 2.0 * LONG:
		out.append({"set": "curtain_run_x", "at": Vector2(x, WarTown.NORTH_IN), "up": 0.0})
		x += LONG
	return out


## Whether the ground point `at` lies under one of the stairs.
static func on_stairs(at: Vector2) -> bool:
	for s: Array in STAIRS:
		var low := _stair_low(s)
		if at.x > FACE and at.x < FACE + STAIR_OUT and at.y > low and at.y < low + STAIR:
			return true
	return false


static func _stair_low(s: Array) -> float:
	return s[1] if s[0] == "curtain_stair_n" else s[1] - STAIR


## The run whose south end is `y`.
static func _run(y: float) -> String:
	for t in TOWERS:
		if t > y - LONG and t - THICK < y:
			return RUNS[0]
	for s: Array in STAIRS:
		var low := _stair_low(s)
		if low + STAIR > y - LONG and low < y:
			return RUNS[0]
	return RUNS[posmod(floori(y / LONG) * 5, 7) % 3]


static func _at(x: float, y: float) -> Vector2:
	return Iso.ground_to_screen(Vector2(x, y)).round()


## The gatehouse's anchor (screen): its south corner.
static func gate_at() -> Vector2:
	return _at(FACE, LONG * 0.5)


## Which picture the gate wears with `blows_left` blows to break: whole above 4, scarred from 4 to 1, a ruin once it is broken.
static func gate_picture(blows_left: int) -> String:
	if blows_left <= 0:
		return "curtain_gate_ruins"
	return "curtain_gate_damaged" if blows_left <= WarFieldArt.GATE_BLOWS / 2 else "curtain_gate"


## The middle of the name plate over the gate's arch (screen). The gatehouse runs up to the right by half a pixel a pixel, and so do the letters.
static func plate_at() -> Vector2:
	return gate_at() + WarFieldAtlas.point("curtain_gate", "plate")


## Where fire burns on the wall (screen points): on each tower, and on the brackets beside the gate that still hang with `blows_left` to break.
static func flames(blows_left := WarFieldArt.GATE_BLOWS) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for t in TOWERS:
		out.append(_at(FACE + PROUD, t) + WarFieldAtlas.point("curtain_tower", "flame"))
	for n: String in ["flame_s", "flame_n"]:
		if WarFieldAtlas.has_point(gate_picture(blows_left), n):
			out.append(gate_at() + WarFieldAtlas.point("curtain_gate", n))
	return out


## The ground point the light of the flame at `at` belongs to, on the wall's face.
static func flame_ground(at: Vector2) -> Vector2:
	return Vector2(FACE, Iso.screen_to_ground(at).y)


## The plate's letters, one by one along the wall's rise: [text, screen point of each letter's base line] with `font`'s own widths.
static func draw_plate(ci: CanvasItem, origin: Vector2, town: String, font: Font) -> void:
	var size := WarFieldArt.PLATE_SIZE
	var mid := plate_at() - origin
	var half := size * 0.5
	var corners := PackedVector2Array([Vector2(-half.x, -half.y + half.x * 0.5), Vector2(half.x, -half.y - half.x * 0.5), Vector2(half.x, half.y - half.x * 0.5),
		Vector2(-half.x, half.y + half.x * 0.5)])
	for i in corners.size():
		corners[i] += mid
	ci.draw_colored_polygon(corners, Color(0.45, 0.10, 0.10))
	corners.append(corners[0])
	ci.draw_polyline(corners, Color(0.96, 0.88, 0.60), 1.0)
	var text := town.to_upper()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var x := -minf(wide, size.x - 4.0) * 0.5
	for i in text.length():
		var w := font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x * minf(1.0, (size.x - 4.0) / wide)
		ci.draw_string(font, (mid + Vector2(x, 3.0 - (x + w * 0.5) * 0.5)).round(), text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.96, 0.88, 0.60))
		x += w
