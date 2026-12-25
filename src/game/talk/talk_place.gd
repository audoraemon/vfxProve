class_name TalkPlace
extends RefCounted
## Where what Mission Talk shows stands on the screen: the point a bubble's tail ends at, an out-loud bubble and its
## stem, and a mark beside an edge arrow. All in interface units, and static, so that each rule can be proved alone.

## How much higher than its speaker a bubble may stand, on a stem of that length, the lowest first.
const LIFTS := [0.0, 14.0, 28.0, 42.0, 56.0]
## The column of the tail keeps this far in from its box's left edge.
const _TAIL_IN := 5.0
## How far from an arrow's disc a mark beside it stands: close by, then one mark farther.
const _BESIDE: Array[float] = [18.0, 34.0]


## The point a bubble over `entry`'s person or place points at: over the tag's label and diamond (and ring) when it is on
## the map, else `head`. `entry` is one of the HUD's tag layout, {} for none.
static func tip(entry: Dictionary, head: Vector2) -> Vector2:
	if entry.is_empty() or String(entry.mode) != "map":
		return head
	var tag: MapTag = entry.tag
	var c: Vector2 = entry.c
	var top := minf(head.y + 1.0, c.y - tag.size - (4.0 if tag.ring >= 0.0 else 0.0))
	if bool(entry.show):
		top = minf(top, (entry.label as Rect2).position.y)
	return Vector2(c.x, top - 1.0).round()


## The place of an out-loud bubble whose words take `words`, pointing at `tip`: {"box", "stem" (its length), "at"
## (Vector2(slide, lift))}, {} when nothing is free. Lowest first, then least to a side; `last` (an "at") is tried before
## all, so a bubble does not move while its place is free. The box and its tail keep off `plates` and `taken`. The stem may
## pass under them: the whole layer is drawn under the HUD, and the faded line before, whose stem may cross the present
## bubble, is drawn first.
static func loud(words: Vector2, tip: Vector2, view: Vector2, plates: Array[Rect2], taken: Array[Rect2], last := Vector2.INF) -> Dictionary:
	if not Rect2(Vector2.ZERO, view).has_point(tip):
		return {}
	var size := words.ceil() + TalkLayer._PAD
	var reach := maxf(size.x * 0.5 - 8.0, 0.0)  # as far as the tail still hangs from the box
	if last.is_finite():
		var again := _try(size, tip, view, plates, taken, last, reach)
		if not again.is_empty():
			return again
	for lift: float in LIFTS:
		for slide: float in TalkLayer.SLIDES:
			var found := _try(size, tip, view, plates, taken, Vector2(slide, lift), reach)
			if not found.is_empty():
				return found
	return {}


static func _try(size: Vector2, tip: Vector2, view: Vector2, plates: Array[Rect2], taken: Array[Rect2], at: Vector2,
		reach: float) -> Dictionary:
	if absf(at.x) > reach:
		return {}
	var tail := TalkLayer._TAIL
	var y := roundf(tip.y - at.y - tail - size.y)
	if y < 0.0 or y + size.y + tail > view.y:
		return {}
	var x := clampf(roundf(tip.x - floorf(size.x * 0.5)) + at.x, 0.0, maxf(view.x - size.x, 0.0))
	var box := Rect2(Vector2(x, y), size)
	var full := box.grow_side(SIDE_BOTTOM, tail)
	if TalkLayer._meets(full, plates) or TalkLayer._meets(full, taken):
		return {}
	return {"box": box, "stem": at.y, "at": at}


## The column of the tail of a box that points at `x`.
static func column(box: Rect2, x: float) -> float:
	return clampf(x, box.position.x + _TAIL_IN, box.end.x - _TAIL_IN - 1.0)


## The stem under the tail of `box`, `length` long: as wide as the tail's tip.
static func stem_rect(box: Rect2, x: float, length: float) -> Rect2:
	return Rect2(column(box, x) - 1.0, box.end.y + TalkLayer._TAIL, 3.0, length)


## A mark's box beside the arrow of `entry` (of the HUD's tag layout), on a screen of `view` and off `plates` (the arrow
## and its label are among them): to a side of it first, then toward the middle. No area when none is free.
static func edge(entry: Dictionary, view: Vector2, plates: Array[Rect2]) -> Rect2:
	var dir: Vector2 = entry.dir
	var disc: Vector2 = (entry.arrow as Vector2) - dir * 5.0
	var side := dir.orthogonal()
	var size := Vector2(TalkMarks.CELL)
	var screen := Rect2(Vector2.ZERO, view)
	for far: float in _BESIDE:
		for way: Vector2 in [side, -side, (side - dir).normalized(), (-side - dir).normalized(), -dir]:
			var box := Rect2((disc + way * far - size * 0.5).round(), size)
			if screen.encloses(box) and not TalkLayer._meets(box, plates):
				return box
	return Rect2()
