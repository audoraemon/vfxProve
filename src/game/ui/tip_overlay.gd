class_name TipOverlay
extends CanvasLayer
## The tutorial's spotlight (spec 5.3): a dim over everything but a hole round the card's target, a pulsing gold frame on the hole, and the card
## (title, text, Next / Got it, Skip tips) beside it. Tips decides what shows and when; this draws it and filters the input by the card's kind:
## an explain card takes every event; an action card with allow `target` lets through only the hole and the card's `keys`; allow `all` lets everything
## through but Enter, Space and Esc. Tips' host rect arrives in the host's own canvas: map_rect() / to_overlay() bring it to this layer (TUT-12).
## Over every screen (10) and the loss warning (7); under pause (20), ChamberPageFade (50), the Fader (100) and the descend transition (101).

## The player pressed Next / Got it, or Enter / Space, on an explain card.
signal next_pressed
## The player said Yes to "Turn tips off?" (Esc, or Skip tips).
signal skip_confirmed
## A show_choice() or the Esc confirm was answered.
signal answered(yes: bool)

const LAYER := 15
const DIM := 0.6
## How far the hole grows past its target, the frame's width, and the frame's alpha range and period (seconds).
const GROW := 4.0
const OUTLINE := 2.0
const PULSE_MIN := 0.55
const PULSE_PERIOD := 1.2
const CARD_W := 280.0
const PAD := 8.0
## The room between the hole and the card.
const GAP := 6.0
const BTN_H := 16.0
const BTN_PAD := 8.0
const NOTCH := 6.0
const TITLE_GAP := 4.0
const CONFIRM_TITLE := "Turn tips off?"
const CONFIRM_TEXT := "You can turn them on again in Options."
const CONFIRM_YES := "Yes"
const CONFIRM_NO := "No"
const SKIP := "Skip tips"
const NEXT := "Next"
const GOT_IT := "Got it"

enum Mode { NONE, CARD, CHOICE, CONFIRM }

var _surface: Surface
var _mode := Mode.NONE
var _under := false  ## a card is up beneath the choice / confirm
var _card := {}
var _last := false
var _hole := Rect2()
var _rect := Rect2()
var _choice := {}
var _choice_yes := ""
var _choice_no := ""
var _hover := -1
var _eat_keys := {}  ## keycodes whose repeat and release are swallowed: they closed a card
var _eat_buttons := {}
var _closed_frame := -1
var _suspended := false  ## hidden while a block holds (Tips._set_hidden): it draws nothing and takes no input


## The surface the overlay draws on and takes input from (a full-area Control).
class Surface extends Control:
	var overlay: TipOverlay

	func _draw() -> void:
		overlay._paint(self)

	func _has_point(point: Vector2) -> bool:
		return overlay.has_point(point)


func _init() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_surface = Surface.new()
	_surface.name = "Surface"
	_surface.overlay = self
	_surface.mouse_filter = Control.MOUSE_FILTER_STOP
	_surface.focus_mode = Control.FOCUS_NONE
	add_child(_surface)
	_surface.size = UiScale.area()


func surface() -> Control:
	return _surface


## --- statics: the numbers a test can check without a node ---------------------------------------------------------------------

## The hole round a target: grown GROW on every side; no target, no hole.
static func hole(target: Rect2) -> Rect2:
	return target.grow(GROW) if target.has_area() else Rect2()


## The frame's alpha at time `t`: PULSE_MIN..1.0, period PULSE_PERIOD, 1.0 at t = 0.
static func pulse(t: float) -> float:
	var phase := fposmod(t, PULSE_PERIOD) / PULSE_PERIOD
	return PULSE_MIN + (1.0 - PULSE_MIN) * (0.5 + 0.5 * cos(TAU * phase))


static func _title_lines(card: Dictionary) -> PackedStringArray:
	return UiTheme.wrap(String(card.get("title", "")), CARD_W - 2.0 * PAD, UiTheme.TEXT_L)


static func _text_lines(card: Dictionary) -> PackedStringArray:
	return UiTheme.wrap(String(card.get("text", "")), TipBook.TEXT_W, UiTheme.TEXT_S)


## The card plate's size: the title at TEXT_L, the text at TEXT_S wrapped to TipBook.TEXT_W, then a row of buttons.
static func card_size(card: Dictionary) -> Vector2:
	var h := PAD + _title_lines(card).size() * UiTheme.LINE_L
	var text := _text_lines(card)
	if text.size() > 0:
		h += TITLE_GAP + text.size() * UiTheme.LINE_S
	h += PAD + BTN_H + PAD
	return Vector2(CARD_W, h)


## Where the card sits: below the hole, else above, right, left (GAP away, centred on the hole, slid to stay inside the area); the first that
## is wholly inside wins. None fits: the side with the most room, clamped inside the area. No hole: centred.
static func card_rect(hole_rect: Rect2, size: Vector2, area: Vector2) -> Rect2:
	var bounds := Rect2(Vector2.ZERO, area)
	if not hole_rect.has_area():
		return _clamped(Rect2(area * 0.5 - size * 0.5, size), area)
	var c := hole_rect.get_center()
	var tries: Array[Rect2] = [
		Rect2(Vector2(clampf(c.x - size.x * 0.5, 0.0, maxf(0.0, area.x - size.x)), hole_rect.end.y + GAP), size),
		Rect2(Vector2(clampf(c.x - size.x * 0.5, 0.0, maxf(0.0, area.x - size.x)), hole_rect.position.y - GAP - size.y), size),
		Rect2(Vector2(hole_rect.end.x + GAP, clampf(c.y - size.y * 0.5, 0.0, maxf(0.0, area.y - size.y))), size),
		Rect2(Vector2(hole_rect.position.x - GAP - size.x, clampf(c.y - size.y * 0.5, 0.0, maxf(0.0, area.y - size.y))), size),
	]
	for r in tries:
		if bounds.encloses(r):
			return r
	var room := [area.y - hole_rect.end.y, hole_rect.position.y, area.x - hole_rect.end.x, hole_rect.position.x]
	var best := 0
	for i in 4:
		if room[i] > room[best]:
			best = i
	return _clamped(tries[best], area)


static func _clamped(r: Rect2, area: Vector2) -> Rect2:
	return Rect2(Vector2(clampf(r.position.x, 0.0, maxf(0.0, area.x - r.size.x)), clampf(r.position.y, 0.0, maxf(0.0, area.y - r.size.y))), r.size)


## Whether `event` (its position in overlay coordinates) goes on to the screen under a card.
static func passes(card: Dictionary, hole_rect: Rect2, event: InputEvent) -> bool:
	if String(card.get("kind", &"")) != "action":
		return false
	var key := event as InputEventKey
	if key != null and key.echo:
		return false
	if key != null and key.keycode == KEY_ESCAPE:
		return true  # Esc is the game's on an action card: pause and Abandon stay reachable while the night runs
	var allow := String(card.get("allow", &""))
	if allow == "all":
		return key == null or not (_is_enter(key) or key.keycode == KEY_SPACE)
	if allow != "target":
		return false
	if key != null:
		var keys: Array = card["keys"] if card.has("keys") else []
		return keys.has(key.keycode) or keys.has(key.physical_keycode)
	var mouse := event as InputEventMouse
	return mouse != null and hole_rect.has_point(mouse.position)


static func _is_enter(key: InputEventKey) -> bool:
	return key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER


## A rect in `from`'s canvas as it lies in `overlay` (a Control on this layer): both are asked for their place on screen.
static func to_overlay(r: Rect2, from: CanvasItem, overlay: Control) -> Rect2:
	return overlay.get_global_transform_with_canvas().affine_inverse() * from.get_global_transform_with_canvas() * r


## --- the card ------------------------------------------------------------------------------------------------------------------

## A host's rect, as this overlay sees it (Rect2() stays empty). Tips calls it with the host's tip_canvas().
func map_rect(r: Rect2, from: CanvasItem) -> Rect2:
	if not r.has_area() or not _surface.is_inside_tree() or not is_instance_valid(from) or not from.is_inside_tree():
		return r
	return to_overlay(r, from, _surface)


## `target` is in overlay coordinates (map_rect() brings a host's rect here); an empty target centres the card.
func show_card(card: Dictionary, target: Rect2, last: bool) -> void:
	_card = card
	_last = last
	_mode = Mode.CARD
	_under = false
	_suspended = false
	_closed_frame = -1
	_place(target)
	_open()
	UiSound.play(&"ui_notice")


## A yes / no question with no target: Enter = yes, Esc = no. answered(yes) tells which.
func show_choice(title: String, text: String, yes: String, no: String) -> void:
	_open_choice({"title": title, "text": text}, yes, no, Mode.CHOICE)


func update_target(target: Rect2) -> void:
	if _card.is_empty() or hole(target) == _hole:
		return
	_place(target)
	_surface.queue_redraw()


## Hide the card while a block holds, or bring it back: nothing is closed, the mode and the card stay. Input passes while hidden.
func suspend(on: bool) -> void:
	if _suspended == on:
		return
	_suspended = on
	visible = _mode != Mode.NONE and not on
	_surface.queue_redraw()


func is_suspended() -> bool:
	return _suspended


func hide_card() -> void:
	_suspended = false
	if _mode == Mode.NONE:
		return
	if _card.get("kind", &"") == &"explain":
		_closed_frame = Engine.get_process_frames()
	_mode = Mode.NONE
	_under = false
	_card = {}
	_hole = Rect2()
	_hover = -1
	visible = false
	_surface.queue_redraw()


## A show_choice() question is on screen (not a card, not the skip confirm).
func choice_up() -> bool:
	return _mode == Mode.CHOICE


func is_up() -> bool:
	return _mode != Mode.NONE


func _place(target: Rect2) -> void:
	var area := UiScale.area()
	_hole = hole(target)
	_rect = card_rect(_hole, card_size(_card), area)


func _open() -> void:
	_surface.position = Vector2.ZERO
	_surface.size = UiScale.area()
	_hover = -1
	visible = true
	_surface.queue_redraw()


func _open_choice(card: Dictionary, yes: String, no: String, mode: Mode) -> void:
	_under = _mode == Mode.CARD
	_mode = mode
	_choice = card
	_choice_yes = yes
	_choice_no = no
	_closed_frame = -1
	_open()


func _ask_skip() -> void:
	_open_choice({"title": CONFIRM_TITLE, "text": CONFIRM_TEXT}, CONFIRM_YES, CONFIRM_NO, Mode.CONFIRM)


func _answer(yes: bool) -> void:
	var was_confirm := _mode == Mode.CONFIRM
	_mode = Mode.CARD if _under else Mode.NONE
	_under = false
	_choice = {}
	_hover = -1
	visible = _mode != Mode.NONE and not _suspended
	_surface.queue_redraw()
	answered.emit(yes)
	if was_confirm and yes:
		skip_confirmed.emit()


## --- input -----------------------------------------------------------------------------------------------------------------------

## Whether a point (overlay coordinates) belongs to the overlay's Control: it takes the click there; elsewhere the click goes on to the screen.
func has_point(p: Vector2) -> bool:
	if _suspended:
		return false
	match _mode:
		Mode.NONE:
			return false
		Mode.CARD:
			if String(_card.get("kind", &"")) == "explain":
				return true
			if String(_card.get("allow", &"")) == "all":
				return _rect.has_point(p)
			return not _hole.has_point(p)
	return true


func _input(event: InputEvent) -> void:
	if handle(event):
		get_viewport().set_input_as_handled()


## What _input does: true when the event is swallowed (it must not reach the screen or the town under it).
func handle(event: InputEvent) -> bool:
	var ev := _local(event)
	var key := ev as InputEventKey
	var button := ev as InputEventMouseButton
	# What closed a card is swallowed whole: the key's repeat and release, the click's release (the town sees none of them).
	if key != null and _eat_keys.has(key.keycode):
		if key.pressed and not key.echo:
			_eat_keys.erase(key.keycode)
		else:
			if not key.pressed:
				_eat_keys.erase(key.keycode)
			return true
	if button != null and _eat_buttons.has(button.button_index):
		if button.pressed:
			_eat_buttons.erase(button.button_index)
		else:
			_eat_buttons.erase(button.button_index)
			return true
	if _mode == Mode.NONE:
		if _closed_frame == Engine.get_process_frames() and ((key != null and key.pressed and not key.echo) or (button != null and button.pressed)):
			_eat(key, button)  # a second press in the frame the card closed
			return true
		return false
	if _suspended:
		return false  # hidden under a block: every event goes on to the screen
	# A release the card does not own is the town's: its press came before the card (a held Ctrl, a camera drag) and must still end.
	if (key != null and not key.pressed) or (button != null and not button.pressed):
		return false
	var motion := ev as InputEventMouseMotion
	if motion != null:
		_set_hover(_button_at(motion.position))
	if _mode == Mode.CHOICE or _mode == Mode.CONFIRM:
		return _handle_choice(key, button)
	return _handle_card(ev, key, button)


func _handle_choice(key: InputEventKey, button: InputEventMouseButton) -> bool:
	if key != null and key.pressed and not key.echo:
		if _is_enter(key):
			_eat(key, null)
			UiSound.play(&"ui_click")
			_answer(true)
		elif key.keycode == KEY_ESCAPE:
			_eat(key, null)
			UiSound.play(&"ui_back")
			_answer(false)
	elif button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var hit := _button_at(button.position)
		if hit == 1 or hit == 2:
			_eat(null, button)
			UiSound.play(&"ui_click")
			_answer(hit == 2)
	return true  # a choice is modal


func _handle_card(ev: InputEvent, key: InputEventKey, button: InputEventMouseButton) -> bool:
	var explain := String(_card.get("kind", &"")) == "explain"
	if key != null and key.keycode == KEY_ESCAPE and not explain:
		return false  # an action card leaves Esc to the game (pause, cancel an aim); Skip tips stays on its button
	if key != null and (_is_enter(key) or key.keycode == KEY_SPACE or key.keycode == KEY_ESCAPE):
		if key.pressed and not key.echo:
			_eat(key, null)
			if key.keycode == KEY_ESCAPE:
				_ask_skip()
			elif explain:
				_press_next()
		return true  # Enter, Space and Esc are the overlay's, held or let go; an action card has no Next
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		var hit := _button_at(button.position)
		if hit == 0 and explain:
			_eat(null, button)
			_press_next()
			return true
		if hit == 1:
			_eat(null, button)
			UiSound.play(&"ui_click")
			_ask_skip()
			return true
	return not passes(_card, _hole, ev)


func _press_next() -> void:
	UiSound.play(&"ui_click")
	next_pressed.emit()


## Remember what closed (or answered) a card so its repeat and release never reach the screen.
func _eat(key: InputEventKey, button: InputEventMouseButton) -> void:
	if key != null:
		_eat_keys[key.keycode] = true
	if button != null:
		_eat_buttons[button.button_index] = true


func _local(event: InputEvent) -> InputEvent:
	if event is InputEventMouse and _surface.is_inside_tree():
		return _surface.make_input_local(event)
	return event


func _set_hover(i: int) -> void:
	if i != _hover:
		_hover = i
		_surface.queue_redraw()


## The button under a point, as an index into _buttons(); -1 = none.
func _button_at(p: Vector2) -> int:
	var b := _buttons()
	for i in b.size():
		if b[i].has_point(p):
			return i
	return -1


## The buttons' rects. A card: [Next (explain only, else empty), Skip tips]. A choice: [empty, no (left), yes (right)].
func _buttons() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _mode == Mode.CHOICE or _mode == Mode.CONFIRM:
		var r := _choice_rect()
		out.append(Rect2())
		out.append(_button(r, _choice_no, false))
		out.append(_button(r, _choice_yes, true))
	else:
		var explain := String(_card.get("kind", &"")) == "explain"
		out.append(_button(_rect, GOT_IT if _last else NEXT, true) if explain else Rect2())
		out.append(_button(_rect, SKIP, false))
	return out


static func _button(plate: Rect2, label: String, right: bool) -> Rect2:
	var w := UiTheme.width(label, UiTheme.TEXT_S) + 2.0 * BTN_PAD
	var x := plate.end.x - PAD - w if right else plate.position.x + PAD
	return Rect2(x, plate.end.y - PAD - BTN_H, w, BTN_H)


func _choice_rect() -> Rect2:
	return card_rect(Rect2(), card_size(_choice), UiScale.area())


## --- drawing -------------------------------------------------------------------------------------------------------------------------

func _process(_delta: float) -> void:
	if _mode == Mode.NONE:
		return
	var a := UiScale.area()
	if _surface.size != a:
		_surface.size = a
		if _mode == Mode.CARD or _under:
			_place(_hole.grow(-GROW) if _hole.has_area() else Rect2())
	_surface.queue_redraw()


func _paint(c: Control) -> void:
	if _mode == Mode.NONE:
		return
	var bounds := Rect2(Vector2.ZERO, c.size)
	var dim := Color(0, 0, 0, DIM)
	var show_hole := (_mode == Mode.CARD or _mode == Mode.CONFIRM and _under) and _hole.intersection(bounds).has_area()
	if show_hole:
		var h := _hole.intersection(bounds)
		c.draw_rect(Rect2(0, 0, bounds.size.x, h.position.y), dim)
		c.draw_rect(Rect2(0, h.end.y, bounds.size.x, bounds.size.y - h.end.y), dim)
		c.draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), dim)
		c.draw_rect(Rect2(h.end.x, h.position.y, bounds.size.x - h.end.x, h.size.y), dim)
		var gold := UiTheme.COL_GOLD
		c.draw_rect(_hole.grow(OUTLINE * 0.5), Color(gold.r, gold.g, gold.b, pulse(Time.get_ticks_msec() / 1000.0)), false, OUTLINE)
	else:
		c.draw_rect(bounds, dim)
	if _mode == Mode.CARD:
		_plate(c, _rect, _card)
		_notch(c)
		_draw_buttons(c, [NEXT if not _last else GOT_IT, SKIP])
	elif _mode == Mode.CHOICE or _mode == Mode.CONFIRM:
		var r := _choice_rect()
		c.draw_rect(bounds, Color(0, 0, 0, 0.35))
		_plate(c, r, _choice)
		_draw_buttons(c, ["", _choice_no, _choice_yes])


func _plate(c: Control, r: Rect2, card: Dictionary) -> void:
	var back := Color(UiTheme.COL_PANEL.r, UiTheme.COL_PANEL.g, UiTheme.COL_PANEL.b, 0.94)
	c.draw_rect(r, back)
	c.draw_rect(r, UiTheme.COL_GOLD_DARK, false, 1.0)
	var y := r.position.y + PAD
	for line in _title_lines(card):
		UiTheme.text(c, Vector2(r.position.x + PAD, y + UiTheme.TEXT_L * 0.85), line, UiTheme.TEXT_L, UiTheme.COL_GOLD)
		y += UiTheme.LINE_L
	var text := _text_lines(card)
	if text.size() > 0:
		y += TITLE_GAP
		for line in text:
			UiTheme.text(c, Vector2(r.position.x + PAD, y + UiTheme.TEXT_S), line, UiTheme.TEXT_S, UiTheme.COL_TEXT)
			y += UiTheme.LINE_S


## A small triangle on the plate's edge that faces the hole.
func _notch(c: Control) -> void:
	if not _hole.has_area():
		return
	var hc := _hole.get_center()
	var r := _rect
	var back := Color(UiTheme.COL_PANEL.r, UiTheme.COL_PANEL.g, UiTheme.COL_PANEL.b, 0.94)
	var pts: PackedVector2Array
	if r.position.y >= _hole.end.y:
		var x := clampf(hc.x, r.position.x + PAD + NOTCH, r.end.x - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(x - NOTCH, r.position.y), Vector2(x, r.position.y - NOTCH), Vector2(x + NOTCH, r.position.y)])
	elif r.end.y <= _hole.position.y:
		var x := clampf(hc.x, r.position.x + PAD + NOTCH, r.end.x - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(x - NOTCH, r.end.y), Vector2(x, r.end.y + NOTCH), Vector2(x + NOTCH, r.end.y)])
	elif r.position.x >= _hole.end.x:
		var y := clampf(hc.y, r.position.y + PAD + NOTCH, r.end.y - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(r.position.x, y - NOTCH), Vector2(r.position.x - NOTCH, y), Vector2(r.position.x, y + NOTCH)])
	else:
		var y := clampf(hc.y, r.position.y + PAD + NOTCH, r.end.y - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(r.end.x, y - NOTCH), Vector2(r.end.x + NOTCH, y), Vector2(r.end.x, y + NOTCH)])
	c.draw_colored_polygon(pts, back)
	c.draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2]]), UiTheme.COL_GOLD_DARK, 1.0)


## `labels` follow _buttons(): an empty label draws nothing.
func _draw_buttons(c: Control, labels: Array) -> void:
	var rects := _buttons()
	for i in mini(rects.size(), labels.size()):
		var r := rects[i]
		var label := String(labels[i])
		if not r.has_area() or label == "":
			continue
		var hot := i == _hover
		c.draw_rect(r, Color(0.2, 0.15, 0.05, 0.95) if hot else Color(0.1, 0.08, 0.04, 0.9))
		c.draw_rect(r, UiTheme.COL_GOLD if hot else UiTheme.COL_GOLD_DARK, false, 1.0)
		var w := UiTheme.width(label, UiTheme.TEXT_S)
		UiTheme.text(c, Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + BTN_H * 0.5 + 4.0), label, UiTheme.TEXT_S, UiTheme.COL_TEXT)
