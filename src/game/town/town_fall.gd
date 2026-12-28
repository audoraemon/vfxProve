class_name TownFall
extends Node2D
## The west branch's source, DAY and NIGHT: a cliff of layered rock where the river begins and a spring that breaks out of it and falls
## in two steps (town_fall.gdshader), in place of the floor's round boulders and striped water. Looks only: nothing stands on it, hides
## behind it or is stopped by it. Two polygons, two draw calls. `--fall=off` keeps the old one.

const LOOK := preload("res://src/game/town/town_fall.gdshader")
const ROCK := preload("res://assets/town/cliff.png")
## How high the cliff stands and how far its shade and the pool reach below it (px).
const TALL := 50.0
const REACH := 44.0
## How far past the water's east bank it runs before it is gone into the ground (ground units).
const TAIL := 1.9
## Where along the branch's width the spring falls, and half its width (px).
const AT := 0.52
const HALF := 27.0

static var _off := false
static var _read := false


## Whether the river's source is this one: it lies on TownWater, so it comes and goes with that.
static func on() -> bool:
	if not _read:
		_read = true
		_off = "--fall=off" in OS.get_cmdline_user_args()
	return not _off and TownRelief.on() and TownLook.active != Town.Look.CURRENT


## Whether ground point `g` lies where the cliff's face shows: a tree's picture there would grow out of the rock.
static func on_face(g: Vector2) -> bool:
	var b := City.current().landmark(&"river_west")
	return b.has_area() and g.x < b.end.x + TAIL * 0.6 and g.y > b.position.y - 1.75 and g.y < b.position.y + 0.1


## The painted trees and plants with none on the face: those there stand back from the edge instead. Pictures only: these are baked
## scenery, which no rule reads.
static func stand_back(pieces: Array[Dictionary]) -> void:
	for d in pieces:
		if on_face(d.at):
			d.at = Vector2(d.at.x, City.current().landmark(&"river_west").position.y - 1.9 - fposmod(d.at.x * 0.37, 0.6))


func setup(night: bool) -> TownFall:
	name = "Fall"
	var b := City.current().landmark(&"river_west")
	var from := Iso.ground_to_screen(Vector2(TownFloor.drawn_area().position.x, b.position.y)).round()
	var bank := (b.end.x - TownFloor.drawn_area().position.x) * 32.0
	var run := bank + TAIL * 32.0
	var mid := (b.position.x + b.size.x * AT - TownFloor.drawn_area().position.x) * 32.0
	_part(0, from, 0.0, run, bank, run, mid, night, 27.0)
	_part(1, from, mid - HALF * 2.6, mid + HALF * 2.6, bank, run, mid, night)
	return self


func _part(part: int, from: Vector2, a: float, b: float, bank: float, run: float, mid: float, night: bool,
		reach := REACH) -> void:
	var m := ShaderMaterial.new()
	m.shader = LOOK
	m.set_shader_parameter("part", part)
	m.set_shader_parameter("rock", ROCK)
	m.set_shader_parameter("start", from)
	m.set_shader_parameter("bank", bank)
	m.set_shader_parameter("run", run)
	m.set_shader_parameter("mid", mid)
	m.set_shader_parameter("half_w", HALF)
	m.set_shader_parameter("night", 1.0 if night else 0.0)
	var poly := Polygon2D.new()
	poly.material = m
	poly.polygon = PackedVector2Array([from + Vector2(a, a * 0.5 - TALL), from + Vector2(b, b * 0.5 - TALL),
		from + Vector2(b, b * 0.5 + reach), from + Vector2(a, a * 0.5 + reach)])
	add_child(poly)
