class_name FlameSprite
extends Node2D
## A burning patch: a few licking tongues of fire from the baked sheet (FireArt), each in its own time. Lives in the y-sorted world at its
## ground point.

const FPS := 11.0

## 0..1 overall size; tween to 0 to burn out.
var strength := 0.0
var size := 1.0
var _tongues: Array = []
var _time := 0.0
var _shown := -1.0


func setup(rng: RandomNumberGenerator, count := 4) -> void:
	for i in count:
		_tongues.append({"x": rng.randf_range(-9.0, 9.0) * size, "y": rng.randf_range(-3.0, 3.0) * size,
			"h": rng.randf_range(12.0, 24.0) * size, "w": rng.randf_range(6.0, 10.0) * size, "phase": rng.randf() * TAU})
	# Back tongues first (smaller y), front ones over them.
	_tongues.sort_custom(func(a, b): return a.y < b.y)


func _process(delta: float) -> void:
	_time += delta
	# A new picture FPS times a second, and at once when it lights or dies down.
	var now := floorf(_time * FPS) + snappedf(strength, 0.1) * 0.5
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if strength <= 0.01:
		return
	var step := int(_time * FPS)
	for i in range(0, _tongues.size(), 2):  # one picture holds several tongues
		var tg: Dictionary = _tongues[i]
		var h: float = tg.h * 1.25 * strength
		if h < 4.0:
			continue
		var pick := fposmod(float(tg.phase) * 0.77, 1.0)
		var frames := FireArt.frames_of("flames", h, pick)
		FireArt.draw(self, frames[(step + int(float(tg.phase) * 5.0)) % frames.size()], Vector2(tg.x * 0.7, tg.y).round())
