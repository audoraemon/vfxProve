class_name HouseDoors
extends Node2D
## People use the door that is painted (docs/superpowers/specs/2026-12-29-homes-in-use.md). The rules have every house's door in the middle of its
## front, the wall down the y axis; more than half of the houses have it painted in the other wall (CityDef.side_doors()). This says where the painted
## one is (HouseLife opens it there, GroundSkin treads the way from there), and draws people coming out of it and going in by it: whoever leaves is
## drawn from that door round the corner to where the rules have them, and whoever goes in is drawn as a figure of their own that walks to it.
## Drawing only: the rules' door point, the ways people take and every die stay as they were. DAY and NIGHT, while HouseLife.moving.
## `--homes=off`: the doors open in the front, as before, and people come and go at once.

## The painted door in a side wall: this share of the wall up from its near corner.
const SIDE_AT := 0.56
## How far from the wall one who comes out begins, and goes round the corner.
const STEP_OUT := 0.1
const CORNER := 0.22
## Units a second round the house, over their own walk; and in a fright.
const PACE := 0.95
const FRIGHT := 3.2
## A figure on its way in is gone after this many seconds at the latest, and fades at the door within FADE.
const LATEST := 4.0
const FADE := 0.22

static var _on := -1
static var _city: CityDef = null
static var _side := {}

var _crowd: Crowd
## Those coming out: [person, the house on this ground, units still to go round it, where they were drawn last].
var _out: Array = []
var _in: Array[Goer] = []


static func on() -> bool:
	if _on < 0:
		_on = 0 if "--homes=off" in OS.get_cmdline_user_args() else 1
	return _on == 1


## Whether the door of the house on `h` is painted in the wall down the x axis.
static func in_side(h: Rect2) -> bool:
	if _city != City.current():
		_city = City.current()
		_side = {}
		for r in _city.side_doors():
			_side[r] = true
	return _side.has(h)


## The painted door's place in the wall of the house on `h`, on the ground.
static func at(h: Rect2) -> Vector2:
	return in_wall(h, in_side(h))


static func in_wall(h: Rect2, side: bool) -> Vector2:
	return Vector2(h.end.x, lerpf(h.end.y, h.position.y, SIDE_AT)) if side else Vector2(h.get_center().x, h.end.y)


## Out of the door, away from the wall.
static func outward(h: Rect2) -> Vector2:
	return Vector2(1.0, 0.0) if in_side(h) else Vector2(0.0, 1.0)


## Before the painted door of `s`, as far out as the rules' door point is before the front, and `beside` units along the wall towards the viewer:
## where its dog stands and its cat sits.
static func step(s: Structure, registry: HouseRegistry, beside := 0.0) -> Vector2:
	var door := registry.door_point(s)
	if not on() or not is_instance_valid(s) or not in_side(s.footprint):
		return door + Vector2(beside, 0.0)
	return at(s.footprint) + Vector2(maxf(door.y - s.footprint.end.y, STEP_OUT), beside)


## The way from before the painted door of the house on `h` to the ground point `to` outside it: round the near corner, never through a wall.
static func way(h: Rect2, to: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([at(h) + outward(h) * STEP_OUT])
	if in_side(h):
		if to.x < h.end.x + 0.02:
			pts.append(h.end + Vector2(CORNER, CORNER * 0.5))
	elif to.y < h.end.y + 0.02:
		pts.append(h.end + Vector2(CORNER * 0.5, CORNER))
	pts.append(to)
	return pts


## The facing of one drawn moving by `d` world pixels.
static func facing(d: Vector2) -> int:
	if d.y < 0.0:
		return PeopleArt.Facing.NE if d.x > 0.0 else PeopleArt.Facing.NW
	return PeopleArt.Facing.SE if d.x > 0.0 else PeopleArt.Facing.SW


static func _long(pts: PackedVector2Array) -> float:
	var d := 0.0
	for i in range(1, pts.size()):
		d += pts[i - 1].distance_to(pts[i])
	return d


## The point `left` units before the end of `pts`.
static func _before_end(pts: PackedVector2Array, left: float) -> Vector2:
	for i in range(pts.size() - 1, 0, -1):
		var d := pts[i - 1].distance_to(pts[i])
		if left <= d:
			return pts[i].lerp(pts[i - 1], left / maxf(d, 0.0001))
		left -= d
	return pts[0]


func setup(crowd: Crowd) -> HouseDoors:
	_crowd = crowd
	y_sort_enabled = true
	if crowd.routine != null:
		crowd.routine.came_out.connect(_on_out)
		crowd.routine.goes_in.connect(_on_in)
	return self


func _exit_tree() -> void:
	for one: Array in _out:
		if is_instance_valid(one[0]):
			(one[0] as Person).come_from(Vector2.ZERO)
	_out.clear()


## `p` came out of `s`: the rules have them before its front.
func _on_out(p: Person, s: Structure) -> void:
	if not (on() and HouseLife.moving) or not is_instance_valid(s) or s.destroyed or not in_side(s.footprint):
		return  # (a house that fell has no door: whoever it held is where it stood)
	var way_out := way(s.footprint, p.ground_pos)
	_out.append([p, s.footprint, _long(way_out), Vector2.INF])
	_step_out(0.0)


## `p` is about to be hidden, gone into `s` from where they stand.
func _on_in(p: Person, s: Structure) -> void:
	if not (on() and HouseLife.moving) or not is_instance_valid(s) or not (SpriteArt.on() and PeopleArt.ready()):
		return
	if Person.view.has_area() and not Person.view.grow(64.0).has_point(p.position):
		return
	var pts := way(s.footprint, p.seen_ground())
	pts.reverse()
	if _long(pts) / PACE > LATEST:
		return
	var g := Goer.new()
	g.info = PeopleArt.info(p.design_worn())
	g.pts = pts
	g.left = _long(pts)
	g.small = p.draw_scale
	_in.append(g)
	add_child(g)
	g.walk(0.0)


func _process(delta: float) -> void:
	_step_out(delta)
	for i in range(_in.size() - 1, -1, -1):
		if not _in[i].walk(delta):
			_in[i].queue_free()
			_in.remove_at(i)


## Those coming out, each a little nearer to where the rules have them. One who falls, freezes or goes in again is there at once.
func _step_out(delta: float) -> void:
	for i in range(_out.size() - 1, -1, -1):
		var one: Array = _out[i]
		var p: Variant = one[0]
		if not is_instance_valid(p):
			_out.remove_at(i)
			continue
		var calm: bool = p.mind == Person.Mind.CALM
		one[2] = float(one[2]) - (PACE if calm else FRIGHT) * delta
		if one[2] <= 0.0 or p.state != DummyEnemy.State.WANDER or p.inside or p.kept or p.is_down() or p.is_frozen() or p.parked:
			if not p.kept:
				p.come_from(Vector2.ZERO)
			_out.remove_at(i)
			continue
		var pts := way(one[1], p.ground_pos)
		var from := _before_end(pts, minf(one[2], _long(pts)))
		p.come_from(Iso.ground_to_screen(from) - Iso.ground_to_screen(p.ground_pos))
		if calm:
			p.show_walk(0.1)
			if one[3] != Vector2.INF and (p.position - one[3]).length_squared() > 0.01:
				p.elbow_face = facing(p.position - one[3])
		one[3] = p.position


## Whether anyone is on the way round a house now (a test).
func moving_now() -> int:
	return _out.size() + _in.size()


## The figure of one going in: their own look, walking the way to the door, gone in it.
class Goer extends Node2D:
	var info: Array
	var pts: PackedVector2Array
	var left := 0.0
	var small := 1.0
	var _t := 0.0
	var _face := 0
	var _drawn := -1

	## `delta` seconds on; false when they are in.
	func walk(delta: float) -> bool:
		_t += delta
		left -= PACE * delta
		if left <= -FADE * PACE or _t > LATEST:
			return false
		var was := position
		position = Iso.ground_to_screen(HouseDoors._before_end(pts, maxf(left, 0.0)))
		var d := Iso.ground_to_screen(pts[1]) - Iso.ground_to_screen(pts[0]) if was == Vector2.ZERO else position - was
		if d.length_squared() > 0.0001:
			_face = HouseDoors.facing(d)
		modulate.a = clampf(1.0 + left / (FADE * PACE), 0.0, 1.0)
		var look := int(_t * 8.0) * 4 + _face
		if look != _drawn:
			_drawn = look
			queue_redraw()
		return true

	func _draw() -> void:
		var row := 4 + _face  # the walk's rows
		var n: int = info[4][row]
		if n <= 0:
			return
		var cell: Vector2 = info[3]
		var frame := int(_t * 8.0) % n
		var src := Rect2(info[0] + Vector2(frame * cell.x, info[9][row] * cell.y), cell)
		var dst := PeopleArt.dst(info, Vector2.ZERO)
		if small != 1.0:
			dst = Rect2(dst.position * small, dst.size * small)
		draw_texture_rect_region(info[6], dst, src, Color.WHITE, false, false)
		PeopleArt.draw_cloth(self, info, row, frame, dst)
