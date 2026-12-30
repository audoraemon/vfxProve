class_name FireBlast
extends Node2D
## One blast of burning gas (FireArt): thrown out of the ground, white-hot, rolling up, cooling into smoke, torn apart. It keeps its own time and
## frees itself when it is over.

## Half its breadth in px.
var size := 34.0
## Which of the sheet's shapes (0-1).
var pick := 0.0
## How fast it burns: 1.0 is about a second.
var speed := 1.0
var _frames: Array[PackedVector2Array] = []
var _age := 0.0
var _shown := -1


func _ready() -> void:
	_frames = FireArt.frames_of("blasts", size, pick)
	position = position.round()


func _process(delta: float) -> void:
	_age += delta * speed
	var f := int(_age * FireArt.blast_fps)
	if f >= _frames.size():
		queue_free()
	elif f != _shown:
		_shown = f
		queue_redraw()


func _draw() -> void:
	if _shown >= 0:
		FireArt.draw(self, _frames[_shown], Vector2.ZERO)
