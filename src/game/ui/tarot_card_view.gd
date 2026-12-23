class_name TarotCardView
extends Control
## One tarot mission card in the World Map's fan (Tarot Mission Cards, Task 4): two child Controls draw the card (`_art` smooth, `_ink` crisp)
## through TarotCard, front or back. The card flips by squeezing its width to nothing and back; the fan owns the hit tests (this never takes
## the mouse). Nothing is created per frame: the children redraw only when something changed, or while face up with living touches.

var face: Dictionary = {}
var index := 0
## 0 front, 1 back; `flip_k` moves toward `flip_to`.
var flip_k := 0.0
var flip_to := 0.0
var lit := 0.0
## The pointer's x across this card (0..1), -1 when it is elsewhere.
var pointer_x := -1.0
## The deal's flight and turn, and the pick's lift (Task 5 writes these): 1 = done / 0 = at rest.
var deal_fly := 1.0
var deal_turn := 1.0
var choose_k := 0.0
var leaving := false
## Another card lies over this one, or the card is hidden: its living touches rest.
var covered := false

var _art: Control
var _ink: Control
var _front := Rect2()
var _back := Rect2()
var _t := 0.0
var _dirty := true
var _was_back := false
var _applied := Rect2()
var _fx := {}
var _last_px := -1.0


func setup(p_face: Dictionary, i: int) -> TarotCardView:
	face = p_face
	index = i
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art = _child(CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, _draw_art)
	_ink = _child(CanvasItem.TEXTURE_FILTER_NEAREST, _draw_ink)
	return self


func _child(filter: CanvasItem.TextureFilter, draw_fn: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = filter
	c.draw.connect(draw_fn)
	add_child(c)
	return c


func place(front: Rect2, back: Rect2) -> void:
	_front = front
	_back = back
	_dirty = true


func set_face(p_face: Dictionary) -> void:
	face = p_face
	_dirty = true


func set_lit(k: float) -> void:
	if not is_equal_approx(k, lit):
		lit = k
		_dirty = true


func showing_back() -> bool:
	return flip_k >= 0.5


## Where the card is drawn now: the front's rect easing to the back's as it turns (the deal and pick offsets come with Task 5).
func drawn_rect() -> Rect2:
	var u := smoothstep(0.0, 1.0, flip_k)
	return Rect2(_front.position.lerp(_back.position, u), _front.size.lerp(_back.size, u))


## `flip_seconds` <= 0 jumps.
func advance(delta: float, flip_seconds: float) -> void:
	if flip_k != flip_to:
		flip_k = flip_to if flip_seconds <= 0.0 else move_toward(flip_k, flip_to, delta / flip_seconds)
		_dirty = true
	var back := showing_back()
	if pointer_x != _last_px:
		_last_px = pointer_x
		_dirty = not back or _dirty
	if back != _was_back:
		_was_back = back
		_dirty = true
	var r := drawn_rect()
	if r != _applied:
		_applied = r
		position = r.position
		if r.size != size:
			size = r.size
			_art.size = r.size
			_ink.size = r.size
			_dirty = true
		pivot_offset = r.size * 0.5
	scale.x = maxf(0.02, absf(cos(PI * flip_k)))
	var alive := not back and not covered and WorldMap.moving and flip_k == flip_to
	if alive:
		_t += delta
	if _dirty or alive:
		_dirty = false
		_art.queue_redraw()
		_ink.queue_redraw()


func _fx_now() -> Dictionary:
	_fx["t"] = _t
	_fx["lit"] = lit
	_fx["shine"] = pointer_x
	return _fx


func _draw_art() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if showing_back():
		TarotCard.draw_back_art(_art, r, face, _fx_now())
	else:
		TarotCard.draw_front_art(_art, r, face, _fx_now())


func _draw_ink() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if showing_back():
		TarotCard.draw_back_ink(_ink, r, face, _fx_now())
	else:
		TarotCard.draw_front_ink(_ink, r, face, _fx_now())
