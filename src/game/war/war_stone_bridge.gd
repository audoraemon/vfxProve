class_name WarStoneBridge
extends Node2D
## The stone bridge the road crosses the river on, at whichever crossing the night draws. Looks only: the crossing is WarField's own open ground (the
## code still calls it the ford), the two parapets stand in the river's own blockers. Two pictures (tools/dev/landmarks/war_bridge.py, in the field's
## one atlas): the deck, level with the road, on the ground under everyone, and the near parapet, sorted with the figures so it hides the feet of
## whoever crosses behind it. While a pit or a crack lies across the crossing it is seen broken; when the hole closes it is whole again.

## The pictures' anchor, off the crossing's middle: the near parapet's outer face at the bridge's east end.
const ANCHOR := Vector2(2.1, 2.2)
## How often it looks at the holes in the ground (seconds).
const LOOK := 0.2
## The ways over it that are looked at for a hole, off its middle line (ground units).
const LANES := [-1.4, 0.0, 1.4]

var field: WarField
var _director: WeakRef
var _broken := false
var _wait := 0.0
var _deck: Piece
var _rail: Piece


class Piece extends Node2D:
	var set_name := ""
	var foot := Vector2.ZERO

	func _draw() -> void:
		WarFieldAtlas.draw(self, set_name, foot)


func setup(f: WarField) -> WarStoneBridge:
	field = f
	name = "StoneBridge"
	y_sort_enabled = true
	var at := Iso.ground_to_screen(spot(f))
	# The deck is ground: over the painted ground and the river, under the field's low things, the marks and the dust. Those layers all sort at the
	# world's middle, in the order they were added, so the deck does too (sorted at its own foot, the northern crossing's lay under the river).
	_deck = _piece("Deck", Vector2.ZERO, WarFieldArt.BACK_Z)
	_deck.foot = at
	_rail = _piece("Rail", at, 0)
	_show()
	return self


## The ground point the pictures' anchor stands on.
static func spot(f: WarField) -> Vector2:
	return Vector2(WarField.STREAM_X + WarField.STREAM_W * 0.5, f.ford_y()) + ANCHOR


func _piece(n: String, at: Vector2, z: int) -> Piece:
	var p := Piece.new()
	p.name = n
	p.position = at
	p.z_index = z
	add_child(p)
	return p


func _show() -> void:
	_deck.set_name = "bridge_deck_broken" if _broken else "bridge_deck"
	_rail.set_name = "bridge_rail_broken" if _broken else "bridge_rail"
	_deck.queue_redraw()
	_rail.queue_redraw()


## Keeps an eye on the holes the battle opens in the ground.
func watch(d: CrusadeDirector) -> void:
	_director = weakref(d)
	look()


func is_broken() -> bool:
	return _broken


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = LOOK
		look()


## Broken while a hole lies anywhere on the crossing.
func look() -> void:
	var d: CrusadeDirector = _director.get_ref() if _director != null else null
	if d == null or d.hazards == null:
		return
	var hole := false
	var r := field.ford()
	for y: float in LANES:
		hole = hole or not d.hazards.blocks(Vector2(r.position.x, field.ford_y() + y), Vector2(r.end.x, field.ford_y() + y), 0.0).is_empty()
	if hole != _broken:
		_broken = hole
		_show()
