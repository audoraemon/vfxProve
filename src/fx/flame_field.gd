class_name FlameField
extends Node2D
## Fires burning here and there on the ground (FireArt's flames), all in one draw call: each takes hold, licks and dies down in its own time. A look
## only, with dice of its own; the effect that makes it tracks it.

const FPS := 11.0
const TAKES := 0.18
## The last share of a fire's life, when it dies down.
const DIES := 0.45

## [place px, height px, born, seconds, shape 0-1], the far ones first.
var _fires: Array[Array] = []
var _dice := RandomNumberGenerator.new()
var _time := 0.0
var _shown := -1


func _init() -> void:
	_dice.seed = 77


## A fire `tall` px high at `at` (px), for `seconds`.
func add(at: Vector2, tall: float, seconds: float) -> void:
	_fires.append([at.round(), tall, _time, seconds, _dice.randf()])
	_fires.sort_custom(func(a: Array, b: Array) -> bool: return a[0].y < b[0].y)


func _process(delta: float) -> void:
	_time += delta
	var now := int(_time * FPS)
	if now == _shown:
		return
	_shown = now
	for i in range(_fires.size() - 1, -1, -1):
		if _time - float(_fires[i][2]) >= float(_fires[i][3]):
			_fires.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for f in _fires:
		var age: float = _time - float(f[2])
		var k: float = age / float(f[3])
		var tall: float = float(f[1]) * minf(age / TAKES, 1.0) * clampf((1.0 - k) / DIES, 0.0, 1.0)
		if tall < 5.0:
			continue
		var frames := FireArt.frames_of("flames", tall, f[4])
		FireArt.draw(self, frames[(_shown + int(float(f[4]) * 97.0)) % frames.size()], f[0])
