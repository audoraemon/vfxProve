class_name WarFieldArt
extends Node2D
## The War Field's greybox art (Crusade War §9, §10): grass, camp ground, road, stream, ford, hill, wood, tents and the town's wall with
## its gatehouse and banner. Two flat layers under the people and a handful of upright pieces (wall, gatehouse, wood, tents) that sort
## with them: never a node per tent or tree. The real painting replaces it later (Task 12).

const WALL_H := 44.0
const FLAT_Z := -9
const GRASS := Color(0.36, 0.50, 0.26)
const GRASS_DARK := Color(0.30, 0.43, 0.22)
const CAMP_GROUND := Color(0.48, 0.42, 0.30)
const ROAD := Color(0.62, 0.52, 0.36)
const WATER := Color(0.28, 0.46, 0.66)
const FORD_COLOR := Color(0.55, 0.55, 0.48)
const HILL_COLOR := Color(0.42, 0.56, 0.30)
const WOOD_COLOR := Color(0.14, 0.30, 0.16)
const WOOD_LIGHT := Color(0.20, 0.40, 0.22)
const TENT := Color(0.86, 0.82, 0.70)
const TENT_SIDE := Color(0.64, 0.58, 0.46)
const STONE_TOP := Color(0.72, 0.70, 0.66)
const STONE_EAST := Color(0.52, 0.50, 0.50)
const STONE_SOUTH := Color(0.62, 0.60, 0.58)
const GATE_WOOD := Color(0.30, 0.20, 0.12)
const CRACK := Color(0.08, 0.05, 0.03)
const ROAD_W := 1.6
## The gate's blows to break (Task 6's GATE_BLOWS; the cracks draw by how many are left of it).
const GATE_BLOWS := 8

var field: WarField
var town_name := ""
var _blows_left := GATE_BLOWS
var _gate_piece: Piece


## One drawn layer or upright piece. `kind`: &"ground", &"water", &"wall", &"wood", &"tents".
class Piece extends Node2D:
	var art: WarFieldArt
	var kind: StringName

	func _draw() -> void:
		art._draw_piece(self)


func setup(f: WarField, town := "") -> WarFieldArt:
	field = f
	town_name = town
	name = "WarFieldArt"
	y_sort_enabled = true
	_piece(&"ground", FLAT_Z, Vector2.ZERO)
	# The wall and wood stand at their front edge's depth so people sort in front of and behind them.
	_gate_piece = _piece(&"wall", 0, Iso.ground_to_screen(Vector2(WarField.WALL.end.x, WarField.WALL.end.y)))
	_piece(&"wood", 0, Iso.ground_to_screen(WarField.WOOD.end))
	_piece(&"tents", 0, Iso.ground_to_screen(Vector2(WarField.CAMP.position.x + 2.0, 12.0)))
	return self


func _piece(kind: StringName, z: int, at: Vector2) -> Piece:
	var p := Piece.new()
	p.name = String(kind)
	p.art = self
	p.kind = kind
	p.z_index = z
	p.position = at
	add_child(p)
	return p


## The besieged town's name on the gatehouse banner.
func set_town(town: String) -> void:
	town_name = town
	if _gate_piece != null:
		_gate_piece.queue_redraw()


## Cracks on the gate by how many blows it has left.
func set_gate(blows_left: int) -> void:
	_blows_left = clampi(blows_left, 0, GATE_BLOWS)
	if _gate_piece != null:
		_gate_piece.queue_redraw()


## How many layers and pieces the field is drawn in (each a handful of batched draws): the greybox's draw budget.
func draw_layers() -> int:
	return get_child_count()


## Where the camp's fires burn (their light pools at NIGHT).
static func fires(_f: WarField) -> Array[Vector2]:
	return [Vector2(-34.0, -14.0), Vector2(-34.0, 0.0), Vector2(-34.0, 14.0)]


## The wall's torches: the gate and either side.
static func torches() -> Array[Vector2]:
	return [Vector2(34.6, -8.0), Vector2(34.6, 0.0), Vector2(34.6, 8.0)]


static func _poly(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([Iso.ground_to_screen(rect.position), Iso.ground_to_screen(Vector2(rect.end.x, rect.position.y)),
		Iso.ground_to_screen(rect.end), Iso.ground_to_screen(Vector2(rect.position.x, rect.end.y))])


static func _fill(c: CanvasItem, rect: Rect2, color: Color, offset := Vector2.ZERO) -> void:
	var pts := _poly(rect)
	for i in pts.size():
		pts[i] += offset
	c.draw_colored_polygon(pts, color)


## A prism: top lifted by `h`, its south and east faces (the ones the camera sees), drawn relative to `offset`.
static func _prism(c: CanvasItem, rect: Rect2, h: float, top: Color, south: Color, east: Color, offset := Vector2.ZERO) -> void:
	var b := _poly(rect)
	for i in b.size():
		b[i] += offset
	var lift := Vector2(0.0, -h)
	# b: 0 north corner, 1 east corner, 2 south corner, 3 west corner
	c.draw_colored_polygon(PackedVector2Array([b[3], b[2], b[2] + lift, b[3] + lift]), south)
	c.draw_colored_polygon(PackedVector2Array([b[2], b[1], b[1] + lift, b[2] + lift]), east)
	c.draw_colored_polygon(PackedVector2Array([b[0] + lift, b[1] + lift, b[2] + lift, b[3] + lift]), top)


func _draw_piece(p: Piece) -> void:
	match p.kind:
		&"ground":
			_draw_ground(p)
		&"wall":
			_draw_wall(p)
		&"wood":
			var o := -p.position
			_prism(p, WarField.WOOD, 26.0, WOOD_LIGHT, WOOD_COLOR, WOOD_COLOR.darkened(0.2), o)
			# a few canopy domes on its top
			for i in 9:
				var g := WarField.WOOD.position + Vector2(2.5 + float(i) * 2.9, 2.0 + float(i % 3) * 2.5)
				p.draw_circle(Iso.ground_to_screen(g) + o + Vector2(0.0, -30.0), 18.0, WOOD_LIGHT.lightened(0.05 * float(i % 3)))
		&"tents":
			for r in WarField.TENTS:
				var c := Iso.ground_to_screen(r.get_center()) - p.position
				p.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 8), c + Vector2(26, 8), c + Vector2(0, -34)]), TENT)
				p.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 8), c + Vector2(26, 8), c + Vector2(0, -34)]), TENT_SIDE)


func _draw_ground(p: Piece) -> void:
	_fill(p, WarField.MAP.grow(6.0), GRASS_DARK)
	_fill(p, WarField.MAP, GRASS)
	_fill(p, field.camp(), CAMP_GROUND)
	_fill(p, field.hill(), HILL_COLOR)
	_fill(p, field.hill().grow(-1.5), HILL_COLOR.lightened(0.10))
	for r in field.stream():
		_fill(p, r, WATER)
	_fill(p, field.ford(), FORD_COLOR)
	var road := field.road()
	var screen := PackedVector2Array()
	for g in road:
		screen.append(Iso.ground_to_screen(g))
	p.draw_polyline(screen, ROAD, ROAD_W * 32.0, true)


func _draw_wall(p: Piece) -> void:
	var o := -p.position
	var w := WarField.WALL
	_prism(p, w, WALL_H, STONE_TOP, STONE_SOUTH, STONE_EAST, o)
	# The gatehouse: a taller block round the gate, with the door on the east face and the cracks the blows leave.
	var gh := Rect2(w.position.x, WarField.GATE_AT.y - 4.0, 2.5, 8.0)
	_prism(p, gh, WALL_H + 22.0, STONE_TOP.lightened(0.06), STONE_SOUTH, STONE_EAST, o)
	var door_a := Iso.ground_to_screen(Vector2(gh.end.x, WarField.GATE_AT.y + 1.6)) + o
	var door_b := Iso.ground_to_screen(Vector2(gh.end.x, WarField.GATE_AT.y - 1.6)) + o
	p.draw_colored_polygon(PackedVector2Array([door_a, door_b, door_b + Vector2(0, -30), door_a + Vector2(0, -30)]), GATE_WOOD)
	var broken := GATE_BLOWS - _blows_left
	for i in broken:
		var t := float(i) / float(GATE_BLOWS)
		var at := door_a.lerp(door_b, 0.15 + 0.7 * t) + Vector2(0.0, -4.0 - 22.0 * fmod(t * 3.7, 1.0))
		p.draw_line(at, at + Vector2(5.0, -9.0), CRACK, 2.0)
		p.draw_line(at + Vector2(5.0, -9.0), at + Vector2(-2.0, -16.0), CRACK, 2.0)
	# The banner over the gate names the town.
	if town_name != "":
		var top := Iso.ground_to_screen(Vector2(gh.end.x, WarField.GATE_AT.y)) + o + Vector2(0.0, -WALL_H - 14.0)
		p.draw_rect(Rect2(top + Vector2(-44.0, -18.0), Vector2(88.0, 22.0)), Color(0.45, 0.10, 0.10))
		var font := ThemeDB.fallback_font
		p.draw_string(font, top + Vector2(-40.0, -2.0), town_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 80.0, 14, Color(0.96, 0.88, 0.60))
