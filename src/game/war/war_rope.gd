class_name WarRope
extends RefCounted
## The haulers' rope (Crusade War 4 C3, art round 1): a 1 px line from each hauler's hands to the end it is tied to (the ram log's rear end, the catapult's winch drum), drawn in the
## engine's own draw while its crew haul. The director gives it the hands (screen px from the engine's draw origin) every step with a `sag` in px: 0 taut on the pull, a couple of px on the
## reach. It holds them SHOW seconds, so a crew that stops hauling drops the rope at once and nothing shows while they push or load.

const SHOW := 0.25
const COLOUR := Color8(93, 62, 38)  # the war atlas's dark brown (the carriage wood's shadow)
const SEGMENTS := 8

var hands := PackedVector2Array()
var sag := 0.0
var _left := 0.0


func set_hands(h: PackedVector2Array, sag_px: float) -> void:
	hands = h
	sag = sag_px
	_left = SHOW


func clear() -> void:
	hands = PackedVector2Array()
	_left = 0.0


func step(delta: float) -> void:
	if _left > 0.0:
		_left = maxf(_left - delta, 0.0)
		if _left <= 0.0:
			hands = PackedVector2Array()


## The hands the rope is held in now (empty unless a crew is hauling).
func ends() -> PackedVector2Array:
	return hands if _left > 0.0 else PackedVector2Array()


## A number that changes whenever what is drawn does.
func signature() -> int:
	if _left <= 0.0 or hands.is_empty():
		return 0
	var sig := 17 + int(sag * 4.0)
	for h in hands:
		sig = sig * 31 + int(h.x) * 7 + int(h.y)
	return sig


## Draws the rope from each hand to `anchor` (both in the canvas item's current coordinates), a 1 px line that hangs `sag` px in the middle.
func draw(ci: CanvasItem, anchor: Vector2) -> void:
	for h in ends():
		var prev := h.round()
		for i in range(1, SEGMENTS + 1):
			var t := float(i) / float(SEGMENTS)
			var p := h.lerp(anchor, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t))
			p = p.round()
			ci.draw_line(prev, p, COLOUR, 1.0)
			prev = p
