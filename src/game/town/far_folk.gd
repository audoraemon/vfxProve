class_name FarFolk
extends RefCounted
## How the people of the countryside past the map's edge are drawn (FarFarms' reapers, Herds' shepherds): the townspeople's own figures,
## with a scythe or a crook in their hands. They are pictures: no citizens, no mission counts them and no rule reads them.

enum Tool { NONE, SCYTHE, CROOK }
const LINE := Color("1f1716")
const WOOD := Color("a5733c")
const STEEL := Color("8d939b")
const SHINE := Color("c9ced3")
## The scythe painted over the older art (`-- --sprites=today`), which has no reaper of its own, through one sweep, for one turned to the right: [until (share of the sweep), the upper hand, the end of the haft, where the
## blade points], pixels from the feet.
const SWEEP := [[0.125, Vector2(1, -10), Vector2(9, -1), Vector2(6, 0)], [0.25, Vector2(2, -10), Vector2(12, -2), Vector2(6, -2)],
	[0.4, Vector2(2, -10), Vector2(11, 0), Vector2(7, 1)], [0.55, Vector2(1, -10), Vector2(8, 2), Vector2(7, 1)], [0.7, Vector2(0, -10), Vector2(4, 3), Vector2(6, 2)],
	[0.85, Vector2(1, -10), Vector2(6, 2), Vector2(6, 1)], [9.0, Vector2(1, -10), Vector2(8, 0), Vector2(6, 0)]]


## Draws `design` in move `anim` (PeopleArt.ANIMS index) `t` seconds in, turned to `facing` (PeopleArt.Facing), feet at the item's middle.
static func paint(c: CanvasItem, design: String, anim: int, facing: int, t: float, tint := Color.WHITE) -> void:
	if not (SpriteArt.on() and PeopleArt.ready() and PeopleArt.has(design)):
		return
	var info := PeopleArt.info(design)
	var row := anim * 4 + facing
	var n: int = maxi(1, info[4][row])
	var f := int(t * PeopleArt.FPS_AT[anim])
	f = mini(f, n - 1) if PeopleArt.ONCE_AT[anim] else f % n
	if PeopleArt.casts() and anim != 4:
		PeopleArt.draw_shadow(c, info, row, f, Vector2.ZERO, TownHour.sun_fall(), TownLook.shadow_colour(TownLook.active))
	else:
		var shade := Person.foot_shadow(PeopleArt.under(info, row, Rect2(-4, -1, 9, 2)), Color(0.0, 0.0, 0.0, 0.28))
		c.draw_rect(shade[0], shade[1])
	var cell: Vector2 = info[3]
	var to := PeopleArt.dst(info, Vector2.ZERO)
	c.draw_texture_rect_region(info[6], to, Rect2(info[0] + Vector2(f * cell.x, info[9][row] * cell.y), cell), tint, false, false)
	PeopleArt.draw_cloth(c, info, row, f, to, tint)


## A reaper of `design` in his move `row` (PeopleArt.Reap) with the scythe in his hands, `step` pictures in, feet at the item's middle; `west`: mirrored.
## False, and nothing drawn, where the art has no such figure.
static func reap(c: CanvasItem, design: String, row: int, step: float, west := false) -> bool:
	var r := PeopleArt.reap_of(design) if SpriteArt.on() and PeopleArt.ready() else {}
	if r.is_empty():
		return false
	var info := PeopleArt.info(design)
	var k: float = info[7]
	var cell := Vector2(r.cell[0], r.cell[1])
	var src := Vector2((int(step) % int(r.frames[row])) * cell.x, row * cell.y)
	var facing := (PeopleArt.Facing.NW if west else PeopleArt.Facing.NE) if row == PeopleArt.Reap.CARRY_NE else (PeopleArt.Facing.SW if west else PeopleArt.Facing.SE)
	var shade := Person.foot_shadow(PeopleArt.under(info, facing, Rect2(-4, -1, 9, 2)), Color(0.0, 0.0, 0.0, 0.28))
	c.draw_rect(shade[0], shade[1])
	var to := Rect2(-Vector2(r.foot[0], r.foot[1]) * k, cell * k)
	if west:
		to.size.x = -to.size.x  # (drawn mirrored in the same place)
	c.draw_texture_rect_region(info[6], to, Rect2(Vector2(r.at[0], r.at[1]) + src, cell), Color.WHITE, false, false)
	if info[10] != Vector2.INF:
		c.draw_texture_rect_region(info[6], to, Rect2(Vector2(r.cloth[0], r.cloth[1]) + src, cell), info[12], false, false)
	return true


## Which way one going `dir` (screen) is turned.
static func turned(dir: Vector2, now: int) -> int:
	if dir.length_squared() < 0.0001:
		return now
	var west := dir.x < 0.0 if absf(dir.x) > 0.02 else now in [PeopleArt.Facing.SW, PeopleArt.Facing.NW]
	if dir.y < -0.02:
		return PeopleArt.Facing.NW if west else PeopleArt.Facing.NE
	return PeopleArt.Facing.SW if west else PeopleArt.Facing.SE


static func _stick(c: CanvasItem, pts: PackedVector2Array, col: Color, line: bool) -> void:
	for p in pts:
		c.draw_rect(Rect2(p, Vector2.ONE).grow(1.0) if line else Rect2(p, Vector2.ONE), LINE if line else col)


static func _run(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(1, int(maxf(absf(b.x - a.x), absf(b.y - a.y))))
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n).round())
	return out


## The scythe `share` of the way through its sweep.
static func scythe(c: CanvasItem, facing: int, share: float) -> void:
	var turn := Vector2(-1.0 if facing in [PeopleArt.Facing.SW, PeopleArt.Facing.NW] else 1.0, 1.0)
	var i := 0
	while share >= float(SWEEP[i][0]):
		i += 1
	var end: Vector2 = SWEEP[i][2] * turn
	_scythe(c, _run(SWEEP[i][1] * turn, end), _run(end, end + SWEEP[i][3] * Vector2(-turn.x, 0.5)))


## The scythe over the shoulder of one who walks back along the row, its blade hanging behind.
static func shouldered(c: CanvasItem, facing: int) -> void:
	var side := -1.0 if facing in [PeopleArt.Facing.SW, PeopleArt.Facing.NW] else 1.0
	var end := Vector2(-6.0 * side, -16.0)
	_scythe(c, _run(Vector2(4.0 * side, -7.0), end), _run(end, end + Vector2(-3.0 * side, 5.0)))


static func _scythe(c: CanvasItem, haft: PackedVector2Array, blade: PackedVector2Array) -> void:
	_stick(c, haft, WOOD, true)
	_stick(c, blade, STEEL, true)
	_stick(c, haft, WOOD, false)
	_stick(c, blade, STEEL, false)
	c.draw_rect(Rect2(blade[blade.size() / 2], Vector2.ONE), SHINE)


## A shepherd's crook, taller than the one who holds it.
static func crook(c: CanvasItem, facing: int) -> void:
	var side := -1.0 if facing in [PeopleArt.Facing.SW, PeopleArt.Facing.NW] else 1.0
	var x := 6.0 * side
	var pts := _run(Vector2(x, -1.0), Vector2(x, -16.0))
	pts.append_array([Vector2(x + side, -17.0), Vector2(x + 2.0 * side, -17.0), Vector2(x + 3.0 * side, -16.0), Vector2(x + 3.0 * side, -15.0)])
	_stick(c, pts, WOOD, true)
	_stick(c, pts, WOOD, false)
