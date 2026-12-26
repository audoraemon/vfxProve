class_name WarCheer
extends Node2D
const BPX157 := preload("res://src/core/bench_prof.gd")
## The besieged town's believers on the wall (polish lane B): a row of townsfolk standing on the wall's walkway above the field, who hop and wave
## their arms as the battle goes on, and cheer louder for a few seconds whenever the god casts (burst()). The town's own people designs, drawn from the
## people atlas (one batch for all of them), redrawn ten times a second. Pure drawing: nothing here is a Person, nothing walks, nothing counts.

const DESIGNS := ["resident_a", "farmer", "resident_b", "caregiver_a", "laborer", "merchant_a", "clergy"]
## Where they stand: the wall's front face x and how high the walkway is above the foot of the wall (screen pixels).
const FRONT_X := 36.4
const TOP := 72.0
const REDRAW := 0.1
const BURST := 2.6

var _t := 0.0
var _acc := 0.0
var _burst_left := 0.0
## {y: ground y along the wall, design: String, facing: int, phase: float}
var _folk: Array[Dictionary] = []


func setup() -> WarCheer:
	name = "WarCheer"
	position = Iso.ground_to_screen(Vector2(40.0, 27.0)) + Vector2(0.0, 2.0)  # sorts with the far wall, just in front of it
	var i := 0
	for y: float in WarFarm.WALL_CHEER_Y:
		_folk.append({"y": y + float((i * 7) % 5 - 2) * 0.12, "design": DESIGNS[i % DESIGNS.size()], "facing": 1 if i % 3 != 0 else 0, "phase": float(i) * 0.83})
		i += 1
	return self


## The god cast something: the wall roars for a few seconds.
func burst() -> void:
	_burst_left = BURST


func is_cheering_hard() -> bool:
	return _burst_left > 0.0


func count() -> int:
	return _folk.size()


func _process(delta: float) -> void:
	var t__ := BPX157.begin()
	_process__raw(delta)
	BPX157.add(&"p:war_cheer", t__)


func _process__raw(delta: float) -> void:
	_t += delta
	_burst_left = maxf(_burst_left - delta, 0.0)
	_acc += delta
	if _acc >= REDRAW:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var t__ := BPX157.begin()
	_draw__raw()
	BPX157.add(&"d:war_cheer", t__)
	BPX157.count(&"nd:war_cheer")


func _draw__raw() -> void:
	if not SpriteArt.on() or not PeopleArt.ready():
		return
	var hard := _burst_left > 0.0
	for f: Dictionary in _folk:
		var design: String = f.design
		if not PeopleArt.has(design):
			continue
		var info := PeopleArt.info(design)
		var anim := PeopleArt.ANIMS.find(&"scream" if hard else &"lookup")
		var row := anim * 4 + int(f.facing)
		var n: int = info[4][row]
		var cell: Vector2 = info[3]
		var frame := int(_t * (11.0 if hard else 7.0) + float(f.phase) * 3.0) % maxi(n, 1)
		var hop := absf(sin(_t * (9.0 if hard else 5.0) + float(f.phase))) * (4.0 if hard else 2.0)
		var src := Rect2(info[0] + Vector2(frame * cell.x, info[9][row] * cell.y), cell)
		var at := Iso.ground_to_screen(Vector2(FRONT_X, f.y)) + Vector2(0.0, -TOP - hop) - position
		var dst := PeopleArt.dst(info, at)
		draw_texture_rect_region(info[6], Rect2(dst.position.round(), dst.size), src)
