class_name TipOverlay
extends CanvasLayer
const BPX149 := preload("res://src/core/bench_prof.gd")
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
## The spotlight reached its target (opened or glided there, or a press snapped it there): the chime plays now and the card comes in.
signal landed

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
## The spotlight's animation (spec: tutorial spotlight animation, style B). Seconds and pixels.
const OPEN_T := 0.35  ## the hole shrinks from the whole area onto the target (ease-out cubic) while the dim fades in
const FLASH_T := 0.2  ## the frame at full alpha after landing, then the pulse
const RIPPLE := 10.0  ## a second outline grows this far outward after landing ...
const RIPPLE_T := 0.3  ## ... fading over this long
const CARD_IN := 0.15  ## the card fades in and rises RISE into place, from landing
const RISE := 6.0
const GLIDE_T := 0.3  ## between cards on one screen: the hole glides old to new (ease-in-out), the dim stays
const OLD_FADE := 0.1  ## the old card fades out first
const CLOSE_T := 0.2  ## the hole grows to the whole area while the dim fades out
const HOLD := 0.08  ## a closing card waits this long for a next card to glide to
const BOB := 3.0  ## the action arrow's bob, px, at BOB_HZ
const BOB_HZ := 1.5
const ARROW := 7.0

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
var _cards: Control  ## the card's own layer: it fades and rises apart from the dim
## The animation: a phase machine driven by advance(dt) (real time, never the scaled delta). _hole stays the live target; the rest is drawn state.
enum Ph { NONE, OPEN, LIVE, GLIDE, CLOSE }
var _ph := Ph.NONE
var _pt := 0.0  ## seconds in the phase (CLOSE: since hide_card)
var _clock := 0.0
var _land_t := 0.0
var _dim_k := 0.0  ## 0..1 of DIM
var _dim0 := 0.0
var _hole_d := Rect2()  ## the hole as drawn; empty = no hole
var _from := Rect2()  ## where a glide or a close starts
var _card_k := 0.0
var _card_dy := 0.0
var _old := {}  ## the card that is fading out: card, rect, hole, last
var _old_k := 0.0
var _old_k0 := 0.0
var _old_t := 0.0
var _chime_due := false
var _last_us := 0


## The surface the overlay draws on and takes input from (a full-area Control).
class Surface extends Control:
	var overlay: TipOverlay

	func _draw() -> void:
		var t__ := BPX149.begin()
		_draw__raw()
		BPX149.add(&"d:tip_overlay/in", t__)
		BPX149.count(&"nd:tip_overlay/in")


	func _draw__raw() -> void:
		overlay._paint(self)

	func _has_point(point: Vector2) -> bool:
		return overlay.has_point(point)


## The card on its own control, so it can fade and rise apart from the dim.
class CardLayer extends Control:
	var overlay: TipOverlay

	func _draw() -> void:
		var t__ := BPX149.begin()
		_draw__raw()
		BPX149.add(&"d:tip_overlay/in", t__)
		BPX149.count(&"nd:tip_overlay/in")


	func _draw__raw() -> void:
		overlay._paint_card(self)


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
	_cards = CardLayer.new()
	_cards.name = "CardLayer"
	(_cards as CardLayer).overlay = self
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cards.focus_mode = Control.FOCUS_NONE
	add_child(_cards)
	_cards.size = UiScale.area()
	_last_us = Time.get_ticks_usec()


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
	# What the spotlight was doing: a card that closed a moment ago (or is replaced), and the hole it had, lets the hole glide to the new target.
	var from := _hole_d
	var can_glide := false
	if _mode == Mode.CARD and _ph != Ph.NONE and not _suspended:
		_stash_old()
		can_glide = true
	elif _mode == Mode.NONE and _ph == Ph.CLOSE:
		can_glide = true  # any close in progress: the hole turns round from where it is, the dim stays where it is
	_card = card
	_last = last
	_mode = Mode.CARD
	_under = false
	_suspended = false
	_closed_frame = -1
	_place(target)
	_open()
	_begin(can_glide, from, true)


## A yes / no question with no target: Enter = yes, Esc = no. answered(yes) tells which.
func show_choice(title: String, text: String, yes: String, no: String) -> void:
	_open_choice({"title": title, "text": text}, yes, no, Mode.CHOICE)


func update_target(target: Rect2) -> void:
	if _card.is_empty() or hole(target) == _hole:
		return
	_place(target)
	if _ph == Ph.LIVE:
		_hole_d = _hole
	_surface.queue_redraw()


## Hide the card while a block holds, or bring it back: nothing is closed, the mode and the card stay. Input passes while hidden.
func suspend(on: bool) -> void:
	if _suspended == on:
		return
	_suspended = on
	visible = _mode != Mode.NONE and not on
	if on and _mode == Mode.NONE:
		_end_close()  # a closing card has nothing left to show once a block holds
	elif not on and _mode == Mode.CARD:
		_begin(false, Rect2(), _chime_due)  # the block lifted: the open plays again; the chime still owed rings at its landing
	_surface.queue_redraw()


func is_suspended() -> bool:
	return _suspended


## The card is gone at once for input (is_up, has_point and the rest are false); the spotlight only draws on: it waits HOLD for a next card to glide
## to, then closes out, and the overlay turns invisible at its end.
func hide_card() -> void:
	var was_suspended := _suspended
	_suspended = false
	if _mode == Mode.NONE:
		return
	if _card.get("kind", &"") == &"explain":
		_closed_frame = Engine.get_process_frames()
	var animate := _mode == Mode.CARD and not was_suspended and _ph != Ph.NONE
	if animate:
		_stash_old()
		_from = _hole_d
		_dim0 = _dim_k
		_ph = Ph.CLOSE
		_pt = 0.0
	else:
		_ph = Ph.NONE
		_dim_k = 0.0
		_hole_d = Rect2()
		_old = {}
	_mode = Mode.NONE
	_under = false
	_card = {}
	_hole = Rect2()
	_hover = -1
	visible = animate
	_surface.queue_redraw()
	_cards.queue_redraw()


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
	_cards.position = Vector2.ZERO
	_cards.size = UiScale.area()
	_hover = -1
	visible = true
	_surface.queue_redraw()


func _open_choice(card: Dictionary, yes: String, no: String, mode: Mode) -> void:
	_under = _mode == Mode.CARD
	if _ph != Ph.NONE:
		_finish()
	if not _under:
		_ph = Ph.LIVE  # a question with no card under it: the plain dim, nothing animates
		_dim_k = 1.0
		_hole_d = Rect2()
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
	if _mode == Mode.NONE:
		_ph = Ph.NONE
		_dim_k = 0.0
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
	# A press during the open or a glide only ends the animation and is swallowed whole (its repeat and release too): a player mashing a key to skip
	# something before the card came must not close it unread. The next press acts. A press during a close ends the close and goes on.
	var pressed := not _suspended and ((key != null and key.pressed and not key.echo) or (button != null and button.pressed and button.button_index <= MOUSE_BUTTON_MIDDLE))
	var esc := key != null and key.keycode == KEY_ESCAPE  # Esc is never lost: it ends the animation and acts (the skip confirm, or pause past an action card)
	if pressed and (_ph == Ph.OPEN or _ph == Ph.GLIDE) and not esc:
		_finish()
		_eat(key, button)
		return true
	if pressed and esc and (_ph == Ph.OPEN or _ph == Ph.GLIDE):
		_finish()
	if pressed and _ph == Ph.CLOSE and _pt >= HOLD:  # a close in its HOLD still waits for a chained card
		_finish()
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
	var t__ := BPX149.begin()
	_process__raw(_delta)
	BPX149.add(&"p:tip_overlay", t__)


func _process__raw(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := clampf(float(now - _last_us) / 1000000.0, 0.0, 0.1)  # real time: the night may be frozen under a card
	_last_us = now
	advance(dt)
	if _mode == Mode.NONE:
		return
	var a := UiScale.area()
	if _surface.size != a:
		_surface.size = a
		_cards.size = a
		if _mode == Mode.CARD or _under:
			_place(_hole.grow(-GROW) if _hole.has_area() else Rect2())
			if _ph == Ph.LIVE:
				_hole_d = _hole
	_surface.queue_redraw()
	_cards.queue_redraw()


## --- the animation -----------------------------------------------------------------------------------------------------------------

static func _ease_out(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


static func _ease_io(u: float) -> float:
	return 4.0 * u * u * u if u < 0.5 else 1.0 - pow(-2.0 * u + 2.0, 3.0) * 0.5


static func _lerp_rect(a: Rect2, b: Rect2, t: float) -> Rect2:
	return Rect2(a.position.lerp(b.position, t), a.size.lerp(b.size, t))


func _bounds() -> Rect2:
	return Rect2(Vector2.ZERO, UiScale.area())


## True while the spotlight moves: the open, a glide, the close, and the landing's flash, ripple and card-in.
func animating() -> bool:
	return _ph == Ph.OPEN or _ph == Ph.GLIDE or _ph == Ph.CLOSE or (_ph == Ph.LIVE and _mode == Mode.CARD and _clock - _land_t < RIPPLE_T)


## The hole as drawn now (empty: none); the dim's alpha (0..DIM); the card's alpha (0..1); the action arrow's bounds (empty: none).
func hole_drawn() -> Rect2:
	return _hole_d


func dim_alpha() -> float:
	return DIM * _dim_k


func card_alpha() -> float:
	return _old_k if _showing_old() else (_card_k if _mode == Mode.CARD else 0.0)


## Move the animation on by `dt` seconds (_process calls it with real time; a test calls it with what it likes).
func advance(dt: float) -> void:
	if _suspended or (_ph == Ph.NONE and _mode == Mode.NONE):
		return
	_clock += dt
	match _ph:
		Ph.OPEN:
			_pt += dt
			var u := clampf(_pt / OPEN_T, 0.0, 1.0)
			_dim_k = lerpf(_dim0, 1.0, u)
			_card_k = 0.0
			_hole_d = _lerp_rect(_bounds(), _hole, _ease_out(u)) if _hole.has_area() else Rect2()
			if _pt >= OPEN_T - 0.0001:
				_land()
		Ph.GLIDE:
			_pt += dt
			_old_t += dt
			var u := clampf(_pt / GLIDE_T, 0.0, 1.0)
			_dim_k = lerpf(_dim0, 1.0, u)
			_card_k = 0.0
			_hole_d = _glide_rect(_ease_io(u))
			_fade_old()
			if _pt >= GLIDE_T - 0.0001:
				_land()
		Ph.LIVE:
			_hole_d = _hole if _mode == Mode.CARD or _under else Rect2()
			_old = {}
			_old_k = 0.0
			var k := clampf((_clock - _land_t) / CARD_IN, 0.0, 1.0)
			_card_k = k
			_card_dy = RISE * (1.0 - _ease_out(k))
		Ph.CLOSE:
			_pt += dt
			_old_t += dt
			_fade_old()
			var u := clampf((_pt - HOLD) / CLOSE_T, 0.0, 1.0)
			_dim_k = _dim0 * (1.0 - u)
			if _from.has_area():
				_hole_d = _lerp_rect(_from, _bounds(), u * u)
			if _pt >= HOLD + CLOSE_T - 0.0001:
				_end_close()
	_sync_card()
	_surface.queue_redraw()
	_cards.queue_redraw()


## The hole of a glide at progress `k`. A side with no hole is a point at the other side's centre: the spotlight irises open from it or
## shuts down to it; no hole on either side, no hole and the dim stays.
func _glide_rect(k: float) -> Rect2:
	if not _from.has_area() and not _hole.has_area():
		return Rect2()
	var a := _from if _from.has_area() else Rect2(_hole.get_center(), Vector2.ZERO)
	var b := _hole if _hole.has_area() else Rect2(_from.get_center(), Vector2.ZERO)
	return _lerp_rect(a, b, k)


func _fade_old() -> void:
	_old_k = _old_k0 * clampf(1.0 - _old_t / OLD_FADE, 0.0, 1.0)
	if _old_k <= 0.0:
		_old = {}


func _showing_old() -> bool:
	return (_ph == Ph.CLOSE or _ph == Ph.GLIDE) and not _old.is_empty() and _old_k > 0.0


## A card was just placed: start the open, or the glide from `from`.
func _begin(glide: bool, from: Rect2, chime: bool) -> void:
	_pt = 0.0
	_chime_due = chime
	_card_k = 0.0
	_card_dy = RISE
	if glide:
		_ph = Ph.GLIDE
		_from = from
		_dim0 = _dim_k
		_hole_d = from
	else:
		_ph = Ph.OPEN
		_dim0 = 0.0
		_dim_k = 0.0
		_old = {}
		_old_k = 0.0
		_hole_d = _bounds() if _hole.has_area() else Rect2()
	_sync_card()


func _land() -> void:
	_ph = Ph.LIVE
	_land_t = _clock
	_dim_k = 1.0
	_hole_d = _hole
	_card_k = 0.0
	_card_dy = RISE
	var chime := _chime_due
	_chime_due = false
	if chime:
		UiSound.play(&"ui_notice")
	landed.emit()


## The end state of whatever the spotlight is doing, at once (a press, or a question coming up).
func _finish() -> void:
	match _ph:
		Ph.OPEN, Ph.GLIDE:
			_land()
			_land_t = _clock - 10.0  # past the flash, the ripple and the card-in
			_card_k = 1.0
			_card_dy = 0.0
			_old = {}
			_old_k = 0.0
		Ph.CLOSE:
			_end_close()
	_sync_card()
	_surface.queue_redraw()
	_cards.queue_redraw()


func _end_close() -> void:
	_ph = Ph.NONE
	_dim_k = 0.0
	_hole_d = Rect2()
	_old = {}
	_old_k = 0.0
	if _mode == Mode.NONE:
		visible = false


## Keep the card that is on screen (it fades out while the spotlight moves on or closes).
func _stash_old() -> void:
	_old = {"card": _card, "rect": _rect, "hole": _hole, "last": _last}
	_old_k0 = _card_k
	_old_k = _old_k0
	_old_t = 0.0


func _sync_card() -> void:
	_cards.modulate.a = card_alpha()
	_cards.position.y = 0.0 if _showing_old() else (_card_dy if _mode == Mode.CARD else 0.0)


## A frame `width` px thick centred on `r`'s edge, drawn as four filled bands (the flash varies the width; an outline needs a constant one).
func _frame(c: Control, r: Rect2, a: float, width: float, col: Color) -> void:
	var o := r.grow(width * 0.5)
	var k := Color(col.r, col.g, col.b, a)
	c.draw_rect(Rect2(o.position, Vector2(o.size.x, width)), k)
	c.draw_rect(Rect2(o.position.x, o.end.y - width, o.size.x, width), k)
	c.draw_rect(Rect2(o.position.x, o.position.y + width, width, o.size.y - 2.0 * width), k)
	c.draw_rect(Rect2(o.end.x - width, o.position.y + width, width, o.size.y - 2.0 * width), k)


## The action card's arrow: two gold chevrons pointing at the hole from the side away from the card, bobbing toward it. Each is three points;
## empty when the card is not an action card, has no hole, or no side has room.
func _arrow_points() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if _mode != Mode.CARD or String(_card.get("kind", &"")) != "action" or not _hole.has_area():
		return out
	var h := _hole
	var cr := _rect
	var bob := BOB * sin(TAU * BOB_HZ * _clock)
	var dirs: Array[Vector2]  # from the hole to the arrow
	if cr.position.y >= h.end.y:
		dirs = [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0)]
	elif cr.end.y <= h.position.y:
		dirs = [Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
	elif cr.position.x >= h.end.x:
		dirs = [Vector2(-1, 0), Vector2(0, -1), Vector2(0, 1)]
	else:
		dirs = [Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]
	# The side is chosen with the bob at both ends, so it never flips while the arrow bobs.
	for d in dirs:
		if _arrow_fits(d, BOB) and _arrow_fits(d, -BOB):
			return _chevrons(d, bob)
	return out


func _chevrons(d: Vector2, bob: float) -> Array[PackedVector2Array]:
	var h := _hole
	var edge := Vector2(h.get_center().x, h.position.y if d.y < 0.0 else h.end.y) if d.y != 0.0 else Vector2(h.position.x if d.x < 0.0 else h.end.x, h.get_center().y)
	var tip := edge + d * (9.0 + bob)
	var side := Vector2(-d.y, d.x) * ARROW
	var pts: Array[PackedVector2Array] = []
	for k in 2:
		var o := d * ARROW * 0.9 * float(k)
		pts.append(PackedVector2Array([tip + o + d * ARROW + side, tip + o, tip + o + d * ARROW - side]))
	return pts


func _arrow_fits(d: Vector2, bob: float) -> bool:
	var pts := _chevrons(d, bob)
	var inside := _bounds().grow(-2.0)
	for ch in pts:
		for p in ch:
			if not inside.has_point(p):
				return false
	return not _arrow_bounds(pts).intersects(_rect)


static func _arrow_bounds(pts: Array[PackedVector2Array]) -> Rect2:
	var r := Rect2(pts[0][0], Vector2.ZERO)
	for ch in pts:
		for p in ch:
			r = r.expand(p)
	return r.grow(3.0)  # the line's half width


func arrow_rect() -> Rect2:
	var pts := _arrow_points()
	return _arrow_bounds(pts) if not pts.is_empty() else Rect2()


func _paint(c: Control) -> void:
	if _mode == Mode.NONE and _ph != Ph.CLOSE:
		return
	var bounds := Rect2(Vector2.ZERO, c.size)
	var dim := Color(0, 0, 0, DIM * _dim_k)
	var cut := _hole_d.intersection(bounds).has_area() and (_mode == Mode.CARD or (_mode == Mode.CONFIRM and _under) or _ph == Ph.CLOSE)
	if cut:
		var h := _hole_d.intersection(bounds)
		c.draw_rect(Rect2(0, 0, bounds.size.x, h.position.y), dim)
		c.draw_rect(Rect2(0, h.end.y, bounds.size.x, bounds.size.y - h.end.y), dim)
		c.draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), dim)
		c.draw_rect(Rect2(h.end.x, h.position.y, bounds.size.x - h.end.x, h.size.y), dim)
		var gold := UiTheme.COL_GOLD
		var since := _clock - _land_t
		var a := 1.0
		var width := OUTLINE
		var col := gold
		match _ph:
			Ph.OPEN:
				a = _dim_k
			Ph.CLOSE:
				a = 1.0 - clampf((_pt - HOLD) / CLOSE_T, 0.0, 1.0)
			Ph.LIVE:
				if since < FLASH_T:  # the landing's flash: full alpha, a thicker, whiter frame easing back
					var f := 1.0 - since / FLASH_T
					width = OUTLINE + 2.5 * f
					col = gold.lerp(Color(1, 1, 0.9), 0.6 * f)
				else:
					a = pulse(since - FLASH_T)
		_frame(c, _hole_d, a, width, col)
		if _ph == Ph.LIVE and since < RIPPLE_T:
			var k := since / RIPPLE_T
			_frame(c, _hole_d.grow(RIPPLE * _ease_out(k)), 0.85 * (1.0 - k), OUTLINE, gold)
		if _ph == Ph.LIVE and _mode == Mode.CARD:
			var gc := Color(gold.r, gold.g, gold.b, _card_k)
			var shade := Color(0, 0, 0, 0.55 * _card_k)
			for chevron in _arrow_points():
				c.draw_polyline(chevron, shade, 6.0)
				c.draw_polyline(chevron, gc, 3.0)
	else:
		c.draw_rect(bounds, dim)
	if _mode == Mode.CHOICE or _mode == Mode.CONFIRM:
		var r := _choice_rect()
		c.draw_rect(bounds, Color(0, 0, 0, 0.35))
		_plate(c, r, _choice)
		_draw_buttons(c, ["", _choice_no, _choice_yes])


## The card layer: the card on screen, or the old one while it fades out. Its alpha and place are the layer's.
func _paint_card(c: Control) -> void:
	if _showing_old():
		var old_rect: Rect2 = _old["rect"]
		_plate(c, old_rect, _old["card"])
		_notch(c, _old["hole"], old_rect)
		var label := GOT_IT if _old["last"] else NEXT
		if String(_old["card"].get("kind", &"")) == "explain":
			_draw_button(c, _button(old_rect, label, true), label, false)
		_draw_button(c, _button(old_rect, SKIP, false), SKIP, false)
	elif _mode == Mode.CARD and _card_k > 0.0:
		_plate(c, _rect, _card)
		_notch(c, _hole, _rect)
		_draw_buttons(c, [NEXT if not _last else GOT_IT, SKIP])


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
func _notch(c: Control, hole_rect: Rect2, plate: Rect2) -> void:
	if not hole_rect.has_area():
		return
	var hc := hole_rect.get_center()
	var r := plate
	var back := Color(UiTheme.COL_PANEL.r, UiTheme.COL_PANEL.g, UiTheme.COL_PANEL.b, 0.94)
	var pts: PackedVector2Array
	if r.position.y >= hole_rect.end.y:
		var x := clampf(hc.x, r.position.x + PAD + NOTCH, r.end.x - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(x - NOTCH, r.position.y), Vector2(x, r.position.y - NOTCH), Vector2(x + NOTCH, r.position.y)])
	elif r.end.y <= hole_rect.position.y:
		var x := clampf(hc.x, r.position.x + PAD + NOTCH, r.end.x - PAD - NOTCH)
		pts = PackedVector2Array([Vector2(x - NOTCH, r.end.y), Vector2(x, r.end.y + NOTCH), Vector2(x + NOTCH, r.end.y)])
	elif r.position.x >= hole_rect.end.x:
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
		_draw_button(c, rects[i], String(labels[i]), i == _hover)


func _draw_button(c: Control, r: Rect2, label: String, hot: bool) -> void:
	if not r.has_area() or label == "":
		return
	c.draw_rect(r, Color(0.2, 0.15, 0.05, 0.95) if hot else Color(0.1, 0.08, 0.04, 0.9))
	c.draw_rect(r, UiTheme.COL_GOLD if hot else UiTheme.COL_GOLD_DARK, false, 1.0)
	var w := UiTheme.width(label, UiTheme.TEXT_S)
	UiTheme.text(c, Vector2(r.position.x + (r.size.x - w) * 0.5, r.position.y + BTN_H * 0.5 + 4.0), label, UiTheme.TEXT_S, UiTheme.COL_TEXT)
