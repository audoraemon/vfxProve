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
## Where the picked card rises to (choose_k 0..1 carries it there).
var rise_to := Rect2()
## The lit goal: `lit` eases to it over WorldMap.HOVER_IN while the map moves, and jumps there at rest.
var lit_goal := 0.0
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
var _was_curling := false
## Seconds this card has been the focused one (the curl and glint come from it).
var _hover := 0.0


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


## True while the deal's flight or turn is still running for this card.
func dealing() -> bool:
	return deal_fly < 1.0 or deal_turn < 1.0


## Where the card is drawn now: the front's rect easing to the back's as it turns, lifted and grown when lit, risen to the page's
## centre when picked, slid down when left behind, and below the page while it waits to be dealt.
func drawn_rect() -> Rect2:
	var dl := dealing()
	var u := 0.0 if dl else smoothstep(0.0, 1.0, flip_k)
	var pos := _front.position.lerp(_back.position, u)
	var sz := _front.size.lerp(_back.size, u)
	if WorldMap.moving and lit > 0.0:
		var w := lit * (1.0 - u)
		var grown := sz * (1.0 + 0.04 * w)
		pos += (sz - grown) * 0.5 - Vector2(0.0, 5.0 * w)
		sz = grown
	if choose_k > 0.0 and not leaving and rise_to.size.x > 0.0:
		var e := smoothstep(0.0, 1.0, choose_k)
		pos = pos.lerp(rise_to.position, e)
		sz = sz.lerp(rise_to.size, e)
	if leaving:
		pos.y += 60.0 * choose_k
	if deal_fly < 1.0:
		pos.y += (1.0 - (1.0 - pow(1.0 - deal_fly, 3.0))) * 240.0
	return Rect2(pos, sz)


## `flip_seconds` <= 0 jumps.
func advance(delta: float, flip_seconds: float) -> void:
	var dl := dealing()
	if dl:
		flip_k = 1.0 - deal_turn  # the deal turns the card face up: back (1) to front (0)
		_dirty = true
	elif flip_k != flip_to:
		flip_k = flip_to if flip_seconds <= 0.0 else move_toward(flip_k, flip_to, delta / flip_seconds)
		_dirty = true
	var moving := WorldMap.moving
	if lit != lit_goal:
		var nl := lit_goal if not moving else move_toward(lit, lit_goal, delta / WorldMap.HOVER_IN)
		set_lit(nl)
	visible = deal_fly > 0.0
	var back := showing_back()
	if pointer_x != _last_px:
		_last_px = pointer_x
		_dirty = not back or _dirty
	if back != _was_back:
		_was_back = back
		_dirty = true
	var alive := not back and not covered and not leaving and not dl and moving and flip_k == flip_to
	if alive:
		_t += delta
		if lit_goal > 0.0:
			_hover += delta
	if lit_goal <= 0.0:
		_hover = 0.0
	var r := drawn_rect()
	if r != _applied:
		_applied = r
		position = r.position
		# The lettering stays on whole units (size and place), however the card grows or lifts.
		_ink.position = r.position.round() - r.position
		if r.size != size:
			size = r.size
			_art.size = r.size
			_ink.size = r.size.round()
			_dirty = true
	pivot_offset = r.size * 0.5
	scale.x = maxf(0.02, absf(cos(PI * flip_k)))
	# The pointer's tilt narrows the painting only: the lettering is never scaled off the pixel grid.
	var tilt_sx := 1.0
	_art.pivot_offset = Vector2(r.size.x * 0.5, 0.0)
	if moving and not dl and pointer_x >= 0.0 and lit > 0.0 and flip_k == 0.0 and not leaving:
		tilt_sx = 1.0 - WorldMap.TILT_MAX * absf(pointer_x - 0.5) * 2.0
		_art.pivot_offset.x = r.size.x if pointer_x < 0.5 else 0.0
	_art.scale.x = tilt_sx
	modulate.a = 1.0 - choose_k if leaving else 1.0
	var curling := _curl_now() > 0.0
	var ink_dirty := _dirty or curling != _was_curling
	_was_curling = curling
	if _dirty or alive:
		_art.queue_redraw()
	if ink_dirty:
		_ink.queue_redraw()
	_dirty = false


func _curl_now() -> float:
	return WorldMap.curl_at(_hover) if WorldMap.moving and lit_goal > 0.0 and not showing_back() else 0.0


func _fx_now() -> Dictionary:
	var curl := _curl_now()
	var glint := -1.0
	if WorldMap.moving and lit_goal > 0.0 and not showing_back():
		glint = WorldMap.glint_at(_hover)
	_fx["t"] = _t
	_fx["lit"] = lit
	_fx["curl"] = curl
	_fx["glint"] = glint
	_fx["shine"] = pointer_x if pointer_x >= 0.0 else glint
	_fx["bare"] = dealing()  # a card still face down in the deal shows the plain back: the emblem side
	return _fx


func _draw_art() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if showing_back():
		TarotCard.draw_back_art(_art, r, face, _fx_now())
	else:
		TarotCard.draw_front_art(_art, r, face, _fx_now())
		if choose_k > 0.0 and not leaving:  # the picked card's rim glows once as it rises
			var a := sin(clampf(choose_k, 0.0, 1.0) * PI)
			for k in 3:
				_art.draw_rect(r.grow(float(k) + 1.0), Color(1.0, 0.85, 0.45, a * (0.55 - 0.15 * float(k))), false, 1.0)


func _draw_ink() -> void:
	var r := Rect2(Vector2.ZERO, _ink.size)
	if showing_back():
		if dealing():
			return
		TarotCard.draw_back_ink(_ink, r, face, _fx_now())
	else:
		TarotCard.draw_front_ink(_ink, r, face, _fx_now())
