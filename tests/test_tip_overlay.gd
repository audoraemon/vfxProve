extends RefCounted
## TipOverlay (Task 3): the hole and the card's place at three window sizes, the pulse, the layer, the input each card kind lets through, the close-frame
## swallow, the Esc confirm, and the host-to-overlay mapping (TUT-12).

const SIZES := [Vector2(640, 360), Vector2(960, 540), Vector2(1920, 1080)]


static func run(t) -> void:
	_geometry(t)
	_pulse_and_layer(t)
	_passes(t)
	await _input(t)
	await _confirm(t)
	await _releases(t)
	await _mapping(t)
	await _resize(t)
	_anim(t)


static func _key(code: Key, pressed := true, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = pressed
	e.echo = echo
	return e


static func _click(p: Vector2, pressed := true, btn := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.position = p
	e.button_index = btn
	e.pressed = pressed
	return e


static func _move(p: Vector2) -> InputEventMouseMotion:
	var e := InputEventMouseMotion.new()
	e.position = p
	return e


static func _card(kind: StringName, allow: StringName, keys: Array = []) -> Dictionary:
	return {"id": &"x", "title": "A title", "text": "Some words to read.", "kind": kind, "allow": allow, "keys": keys, "target": &"t"}


static func _geometry(t) -> void:
	t.check(TipOverlay.hole(Rect2(10, 10, 20, 20)) == Rect2(6, 6, 28, 28) and TipOverlay.hole(Rect2()) == Rect2(), "hole: grown 4, empty stays empty")
	var card := _card(&"explain", &"")
	card["text"] = "A line of text that is long enough to wrap onto a second line of the plate here."
	var size := TipOverlay.card_size(card)
	t.check(size.x == TipOverlay.CARD_W and size.y > 60.0 and size.y < 140.0, "card_size: 280 wide, a plate under 140 high (%s)" % size)
	var longer := _card(&"explain", &"")
	longer["text"] = ""
	t.check(TipOverlay.card_size(longer).y < size.y, "card_size: no text, a shorter plate")
	var bad := 0
	var cases := 0
	for area: Vector2 in SIZES:
		UiScale.set_test_area(Vector2i(area))
		var w := area.x
		var h := area.y
		var targets: Array[Rect2] = [
			Rect2(0, 0, 30, 20), Rect2(w - 30, 0, 30, 20), Rect2(0, h - 20, 30, 20), Rect2(w - 30, h - 20, 30, 20),
			Rect2(w * 0.5 - 15, 0, 30, 20), Rect2(w * 0.5 - 15, h - 20, 30, 20), Rect2(0, h * 0.5 - 10, 30, 20), Rect2(w - 30, h * 0.5 - 10, 30, 20),
			Rect2(w * 0.5 - 15, h * 0.5 - 10, 30, 20), Rect2(w * 0.2, 0, w * 0.6, 24),
		]
		for target in targets:
			var hole := TipOverlay.hole(target)
			var c := TipOverlay.card_rect(hole, size, area)
			cases += 1
			if not (Rect2(Vector2.ZERO, area).encloses(c) and not c.intersects(hole)):
				bad += 1
				printerr("card_rect: area %s target %s -> %s" % [area, target, c])
		t.check(TipOverlay.card_rect(Rect2(), size, area).get_center().distance_to(area * 0.5) < 1.0, "no target: centred at %s" % area)
		UiScale.clear_test_area()
	t.check(bad == 0 and cases == 30, "card_rect: inside the area and off the hole, %d cases at three sizes (bad=%d)" % [cases, bad])
	# Tries below first; a hole that fills the bottom pushes the card above it.
	var area := Vector2(640, 360)
	var below := TipOverlay.card_rect(TipOverlay.hole(Rect2(300, 100, 40, 20)), size, area)
	t.check(is_equal_approx(below.position.y, TipOverlay.hole(Rect2(300, 100, 40, 20)).end.y + TipOverlay.GAP), "card_rect: below the hole, GAP away")
	var above := TipOverlay.card_rect(TipOverlay.hole(Rect2(300, 300, 40, 40)), size, area)
	t.check(above.end.y <= 296.0, "card_rect: no room below, above")
	var squeezed := TipOverlay.card_rect(Rect2(0, 0, 640, 340), size, area)  # nothing fits: the side with most room, clamped inside
	t.check(Rect2(Vector2.ZERO, area).encloses(squeezed), "card_rect: no side fits, still inside the area")


static func _pulse_and_layer(t) -> void:
	var lo := 9.0
	var hi := -9.0
	var periodic := true
	for i in 121:
		var x := i * 0.01
		var p := TipOverlay.pulse(x)
		lo = minf(lo, p)
		hi = maxf(hi, p)
		if absf(p - TipOverlay.pulse(x + 1.2)) > 0.0001:
			periodic = false
	t.check(TipOverlay.pulse(0.0) >= 0.55 and lo >= 0.55 - 0.0001 and lo < 0.56 and hi <= 1.0 + 0.0001 and hi > 0.99, "pulse spans 0.55..1.0 (%f..%f)" % [lo, hi])
	t.check(periodic, "pulse: period 1.2")
	t.check(TipOverlay.LAYER == 15 and TipOverlay.LAYER > ThreatAlert.LAYER and TipOverlay.LAYER < 20 and TipOverlay.LAYER < ChamberPageFade.LAYER, "layer 15: over the loss warning, under pause and the page fade")


static func _passes(t) -> void:
	var hole := Rect2(100, 100, 40, 40)
	var inside := _click(Vector2(120, 120))
	var outside := _click(Vector2(10, 10))
	var explain := _card(&"explain", &"")
	t.check(not TipOverlay.passes(explain, hole, inside) and not TipOverlay.passes(explain, hole, outside) and not TipOverlay.passes(explain, hole, _key(KEY_A)), "explain: nothing passes, not even the hole")
	var target := _card(&"action", &"target", [KEY_1, KEY_Z])
	t.check(TipOverlay.passes(target, hole, inside) and not TipOverlay.passes(target, hole, outside), "target: a click in the hole passes, one outside does not")
	t.check(TipOverlay.passes(target, hole, _key(KEY_1)) and TipOverlay.passes(target, hole, _key(KEY_Z)) and not TipOverlay.passes(target, hole, _key(KEY_Q)), "target: the card's keys pass, KEY_Q does not")
	t.check(TipOverlay.passes(target, hole, _key(KEY_1, false)) and not TipOverlay.passes(target, hole, _key(KEY_1, true, true)), "target: a key's release passes, its echo never")
	var all := _card(&"action", &"all")
	t.check(TipOverlay.passes(all, hole, outside) and TipOverlay.passes(all, hole, _move(Vector2(5, 5))) and TipOverlay.passes(all, hole, _click(Vector2(5, 5), true, MOUSE_BUTTON_WHEEL_UP)), "all: drags, clicks and the wheel pass")
	t.check(TipOverlay.passes(all, hole, _key(KEY_W)) and not TipOverlay.passes(all, hole, _key(KEY_ENTER)) and not TipOverlay.passes(all, hole, _key(KEY_SPACE))
		and TipOverlay.passes(all, hole, _key(KEY_ESCAPE)) and not TipOverlay.passes(all, hole, _key(KEY_W, true, true)), "all: every key but Enter and Space (Esc is the game's); an echo never")
	t.check(TipOverlay.passes(target, hole, _key(KEY_ESCAPE)) and not TipOverlay.passes(explain, hole, _key(KEY_ESCAPE)), "Esc passes on an action card (target too), never on an explain card")
	var keyless := _card(&"action", &"target")
	keyless.erase("keys")
	t.check(not TipOverlay.passes(keyless, hole, _key(KEY_1)) and TipOverlay.passes(keyless, hole, inside), "target with no keys: none pass")


## A node tree for the overlay: it sits on the test's root so its Control has a canvas.
static func _up(t, card: Dictionary, target := Rect2(100, 100, 40, 40), last := false) -> TipOverlay:
	var o := TipOverlay.new()
	t.root.add_child(o)
	o.show_card(card, target, last)
	return o


static func _input(t) -> void:
	await t.process_frame
	UiSound.asked.clear()
	var o := _up(t, _card(&"explain", &""), Rect2(300, 150, 40, 20))
	t.check(o.is_up() and o.visible and not UiSound.asked.has(&"ui_notice"), "show_card: up, visible, no chime before the spotlight lands")
	o.advance(0.4)
	t.check(UiSound.asked.has(&"ui_notice"), "the spotlight landing: ui_notice")
	var nexts := [0]
	o.next_pressed.connect(func() -> void: nexts[0] += 1)
	t.check(o.handle(_key(KEY_ENTER)), "explain: Enter is swallowed")
	t.check(nexts[0] == 1, "explain: Enter emits next_pressed once")
	for i in 2:
		o.handle(_key(KEY_ENTER, true, true))
	o.handle(_key(KEY_ENTER, false))
	t.check(nexts[0] == 1, "explain: two frames of Enter echo and the release emit nothing more (%d)" % nexts[0])
	t.check(o.handle(_key(KEY_SPACE)) and nexts[0] == 2, "explain: Space is a Next as well")
	o.handle(_key(KEY_SPACE, false))
	# Close by the Next button: the press and its release never reach the town, nor a second press in the closing frame.
	var next_rect: Rect2 = o._buttons()[0]
	t.check(next_rect.has_area() and o.handle(_click(next_rect.get_center())) and nexts[0] == 3, "explain: the Next button emits and swallows its click")
	o.hide_card()
	t.check(not o.is_up() and o.visible, "hide_card: down for input, the spotlight still closing")
	o.advance(0.5)
	t.check(not o.visible, "hide_card: invisible once the close ends")
	t.check(o.handle(_click(next_rect.get_center(), false)), "the click's release is swallowed after the card closed")
	t.check(o.handle(_click(Vector2(5, 5))), "a press in the frame a card closed is swallowed")
	await t.process_frame
	t.check(not o.handle(_click(Vector2(5, 5))) and not o.handle(_key(KEY_ENTER, false)), "a frame later, with no card, nothing is swallowed")
	# The last card says Got it.
	o.show_card(_card(&"explain", &""), Rect2(300, 150, 40, 20), true)
	t.check(o._buttons()[0].has_area() and o._buttons()[0].size.x != next_rect.size.x, "the last card's button is Got it (wider than Next)")
	o.hide_card()
	o.free()

	# An action card has no Next: Enter and Space do nothing; Skip tips stays on its button, Esc is the game's.
	var a := _up(t, _card(&"action", &"all"), Rect2())
	var presses := [0]
	a.next_pressed.connect(func() -> void: presses[0] += 1)
	t.check(a.handle(_key(KEY_ENTER)) and a.handle(_key(KEY_SPACE)) and presses[0] == 0, "action card: Enter and Space swallowed, no Next")
	t.check(not a._buttons()[0].has_area() and a._buttons()[1].has_area(), "action card: no Next button, Skip tips stays")
	t.check(not a.handle(_key(KEY_ESCAPE)) and not a.handle(_key(KEY_ESCAPE, false)) and a._mode == TipOverlay.Mode.CARD, "I1, action card: Esc and its release pass to the game, no confirm")
	var skip: Rect2 = a._buttons()[1]
	t.check(a.handle(_click(skip.get_center())) and a._mode == TipOverlay.Mode.CONFIRM, "I1, action card: the Skip tips button still asks to turn tips off")
	a.handle(_click(skip.get_center(), false))
	t.check(a.handle(_key(KEY_ESCAPE)) and a._mode == TipOverlay.Mode.CARD, "I1: with the confirm up Esc is No (the confirm is modal)")
	a.handle(_key(KEY_ESCAPE, false))
	# F10: on an `all` card the Control takes only the plate; a drag and the wheel elsewhere reach the unhandled input.
	var plate: Rect2 = a._rect
	var far := Vector2(2, 2) if not plate.has_point(Vector2(2, 2)) else plate.end + Vector2(5, 5)
	t.check(a.has_point(plate.get_center()) and not a.has_point(far), "F10, all: the Control takes the plate only")
	t.check(not a.handle(_move(far)) and not a.handle(_click(far, true, MOUSE_BUTTON_WHEEL_UP)) and not a.handle(_click(far)), "F10, all: a drag, the wheel and a click pass")
	t.check(not a.handle(_key(KEY_W)), "all: other keys pass")
	a.free()
	var tg := _up(t, _card(&"action", &"target", [KEY_1]), Rect2(300, 150, 40, 20))
	tg.advance(1.0)  # a press during the opening only finishes it
	t.check(tg.has_point(Vector2(5, 5)) and not tg.has_point(Vector2(320, 160)), "F10, target: the Control takes everything but the hole")
	t.check(not tg.handle(_click(Vector2(320, 160))) and tg.handle(_click(Vector2(5, 5))) and not tg.handle(_key(KEY_1)) and tg.handle(_key(KEY_Q)), "target: the hole's click and its keys pass, the rest is swallowed")
	tg.free()
	var ex := _up(t, _card(&"explain", &""), Rect2(300, 150, 40, 20))
	t.check(ex.has_point(Vector2(5, 5)) and ex.has_point(Vector2(320, 160)), "explain: the Control takes everywhere")
	ex.free()
	# C1: a suspended card draws nothing, takes nothing and swallows nothing; it keeps its mode and comes back.
	for kind in [[&"explain", &""], [&"action", &"all"], [&"action", &"target"]]:
		var s := _up(t, _card(kind[0], kind[1], [KEY_1]), Rect2(300, 150, 40, 20))
		s.suspend(true)
		t.check(s.is_up() and s.is_suspended() and not s.visible and not s.has_point(Vector2(5, 5)) and not s.has_point(s._rect.get_center()), "%s/%s: suspended: not visible, no point" % kind)
		t.check(not s.handle(_click(Vector2(5, 5))) and not s.handle(_key(KEY_ENTER)) and not s.handle(_key(KEY_ESCAPE)) and not s.handle(_move(Vector2(5, 5))), "%s/%s: suspended: every event passes" % kind)
		s.suspend(false)
		t.check(s.visible and not s.is_suspended() and s.has_point(Vector2(5, 5)) == (kind[0] == &"explain" or kind[1] == &"target"), "%s/%s: back when the block lifts" % kind)
		s.suspend(true)
		s.hide_card()
		t.check(not s.is_suspended() and not s.is_up(), "%s/%s: hide_card clears the suspension" % kind)
		s.free()
	var none := TipOverlay.new()
	t.root.add_child(none)
	t.check(not none.has_point(Vector2(5, 5)) and not none.handle(_key(KEY_ENTER)) and not none.handle(_key(KEY_ESCAPE)), "no card: no point, nothing swallowed")
	none.free()


static func _confirm(t) -> void:
	var o := _up(t, _card(&"explain", &""), Rect2(300, 150, 40, 20))
	o.advance(1.0)
	var log := []
	o.answered.connect(func(yes: bool) -> void: log.append(["answered", yes]))
	o.skip_confirmed.connect(func() -> void: log.append(["skip"]))
	t.check(o.handle(_key(KEY_ESCAPE)) and o._mode == TipOverlay.Mode.CONFIRM, "Esc on a card asks to turn tips off")
	t.check(o.handle(_key(KEY_ESCAPE, false)), "Esc's release is swallowed")
	t.check(o.handle(_key(KEY_ESCAPE)) and o._mode == TipOverlay.Mode.CARD and log == [["answered", false]], "Esc again is No: back to the card, no skip")
	o.handle(_key(KEY_ESCAPE, false))
	log.clear()
	o.handle(_key(KEY_ESCAPE))
	o.handle(_key(KEY_ESCAPE, false))
	var yes: Rect2 = o._buttons()[2]
	t.check(yes.has_area() and o.handle(_click(yes.get_center())) and log == [["answered", true], ["skip"]], "the Yes button: answered(true) then skip_confirmed (%s)" % [log])
	o.handle(_click(yes.get_center(), false))
	log.clear()
	o.handle(_move(Vector2(5, 5)))
	o.handle(_key(KEY_ESCAPE))
	o.handle(_key(KEY_ESCAPE, false))
	t.check(o.handle(_key(KEY_ENTER)) and log == [["answered", true], ["skip"]], "Enter on the confirm is Yes")
	o.hide_card()
	# show_choice: Enter = yes, Esc = no, no skip signal.
	log.clear()
	o.show_choice("Pick", "One of two.", "Go", "Stay")
	t.check(o.is_up() and o.handle(_key(KEY_ENTER)) and log == [["answered", true]] and not o.is_up(), "show_choice: Enter = yes, closes, no skip_confirmed")
	o.handle(_key(KEY_ENTER, false))
	log.clear()
	o.show_choice("Pick", "One of two.", "Go", "Stay")
	t.check(o.handle(_key(KEY_ESCAPE)) and log == [["answered", false]] and not o.is_up(), "show_choice: Esc = no")
	o.handle(_key(KEY_ESCAPE, false))
	t.check(o.handle(_click(Vector2(1, 1))) == false, "no choice up: a click passes")
	o.free()


static func _releases(t) -> void:
	# A press from before the card opened ends normally: its release is the town's. A card-owned press's release is swallowed.
	var cases := [[_card(&"explain", &""), "explain"], [_card(&"action", &"target", [KEY_1]), "target"], [_card(&"action", &"all"), "all"]]
	for c in cases:
		var o := _up(t, c[0], Rect2(300, 150, 40, 20))
		var name: String = c[1]
		t.check(not o.handle(_key(KEY_CTRL, false)) and not o.handle(_key(KEY_W, false)) and not o.handle(_key(KEY_Q, false)), "%s: a key released with no card-owned press passes" % name)
		t.check(not o.handle(_click(Vector2(5, 5), false)) and not o.handle(_click(Vector2(320, 160), false, MOUSE_BUTTON_RIGHT)), "%s: a mouse release with no card-owned press passes" % name)
		t.check(not o.handle(_key(KEY_ENTER, false)) and not o.handle(_key(KEY_ESCAPE, false)), "%s: an Enter or Esc release the card did not take passes" % name)
		if name != "all":
			t.check(o.handle(_move(Vector2(5, 5))) and o.handle(_click(Vector2(5, 5))), "%s: motion and presses outside are still swallowed" % name)
		o.hide_card()
		o.free()
	var e := _up(t, _card(&"explain", &""), Rect2(300, 150, 40, 20))
	e.handle(_key(KEY_ENTER))
	t.check(e.handle(_key(KEY_ENTER, false)) and not e.handle(_key(KEY_ENTER, false)), "a card-owned Enter's release is swallowed once, then it is the town's")
	var nr: Rect2 = e._buttons()[0]
	e.handle(_click(nr.get_center()))
	t.check(e.handle(_click(nr.get_center(), false)) and not e.handle(_click(nr.get_center(), false)), "a card-owned click's release is swallowed once")
	e.free()


static func _mapping(t) -> void:
	var o := TipOverlay.new()
	t.root.add_child(o)
	var host_layer := CanvasLayer.new()
	host_layer.layer = 10
	t.root.add_child(host_layer)
	var r := Rect2(10, 20, 30, 40)
	for area: Vector2i in [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1920, 1080)]:
		UiScale.set_test_area(area)
		var frame := UiScale.design_frame(host_layer, Control.MOUSE_FILTER_STOP)
		await t.process_frame
		var got := o.map_rect(r, frame)
		var f := UiScale.frame_scale()
		var off := UiScale.design_offset()
		var want := Rect2(off + r.position * f, r.size * f)
		t.check(absf(got.position.x - want.position.x) < 0.01 and absf(got.position.y - want.position.y) < 0.01
			and absf(got.size.x - want.size.x) < 0.01 and absf(got.size.y - want.size.y) < 0.01, "to_overlay at %s maps by frame_scale %s and design_offset (%s vs %s)" % [area, f, got, want])
		t.check(TipOverlay.to_overlay(r, frame, o.surface()).is_equal_approx(got) and o.map_rect(Rect2(), frame) == Rect2(), "to_overlay is what map_rect does at %s; empty stays empty" % area)
		frame.get_parent().free()
	UiScale.clear_test_area()
	host_layer.free()
	o.free()


## The window changes size while a card is up: the card stays inside the area and off the hole.
static func _resize(t) -> void:
	UiScale.set_test_area(Vector2i(1920, 1080))
	var o := _up(t, _card(&"explain", &""), Rect2(1500, 900, 200, 60))
	var bad := 0
	for area: Vector2i in [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1920, 1080), Vector2i(640, 360)]:
		UiScale.set_test_area(area)
		await t.process_frame
		var a := Vector2(area)
		o.update_target(Rect2(a.x * 0.7, a.y * 0.8, 60, 30))  # the host re-measures its target for the new area
		var rect: Rect2 = o._rect
		if not (Rect2(Vector2.ZERO, a).encloses(rect) and not rect.intersects(o._hole)) or o.surface().size != a:
			bad += 1
			printerr("resize: area %s card %s hole %s surface %s" % [a, rect, o._hole, o.surface().size])
	t.check(bad == 0, "a resize with a card up: the card stays inside the area and off the hole, the surface follows (bad=%d)" % bad)
	# Without the host re-measuring: the overlay re-places the card itself from its last target.
	UiScale.set_test_area(Vector2i(1920, 1080))
	await t.process_frame
	var big: Rect2 = o._rect
	UiScale.set_test_area(Vector2i(640, 360))
	await t.process_frame
	var small: Rect2 = o._rect
	t.check(Rect2(Vector2.ZERO, Vector2(640, 360)).encloses(small) and big != small and o.surface().size == Vector2(640, 360), "the overlay re-places its card on a resize by itself")
	UiScale.clear_test_area()
	o.free()


## The spotlight's animation (spec: style B): driven by advance(), never by wall time (no await in here: _process must not run).
static func _anim(t) -> void:
	UiScale.set_test_area(Vector2i(960, 540))
	var area := Rect2(Vector2.ZERO, Vector2(960, 540))
	var a_t := Rect2(300, 150, 40, 20)
	var b_t := Rect2(700, 400, 60, 30)
	var ha := TipOverlay.hole(a_t)
	var hb := TipOverlay.hole(b_t)
	# open
	UiSound.asked.clear()
	var o := _up(t, _card(&"explain", &""), a_t)
	var landed := [0]
	o.landed.connect(func() -> void: landed[0] += 1)
	t.check(o.dim_alpha() == 0.0 and o.hole_drawn() == area and o.card_alpha() == 0.0 and o.animating(), "open: starts undimmed, the hole the whole area, no card, animating")
	o.advance(0.175)
	var mid := o.hole_drawn()
	t.check(area.encloses(mid) and mid != area and mid.encloses(ha) and mid != ha, "open: half way the hole lies between the area and the target (%s)" % mid)
	t.check(o.dim_alpha() > 0.0 and o.dim_alpha() < TipOverlay.DIM and landed[0] == 0, "open: the dim is part way and nothing has landed")
	o.advance(0.175)
	t.check(o.hole_drawn() == ha and is_equal_approx(o.dim_alpha(), TipOverlay.DIM) and landed[0] == 1, "open: lands exactly on the hole, full dim, landed once")
	t.check(o.card_alpha() == 0.0 and UiSound.asked.has(&"ui_notice"), "open: the card is not in yet, the chime plays at landing")
	o.advance(0.15)
	t.check(o.card_alpha() == 1.0 and o.animating(), "open: the card is in after CARD_IN (the ripple still runs)")
	o.advance(TipOverlay.RIPPLE_T)
	t.check(not o.animating() and landed[0] == 1, "open: nothing animates after the ripple; landed stays once")
	# glide: a chained card inside HOLD
	var dips := 0
	o.hide_card()
	t.check(not o.is_up() and not o.has_point(Vector2(5, 5)) and not o.choice_up(), "close: is_up, has_point false the moment hide_card is called")
	o.advance(0.05)
	if not is_equal_approx(o.dim_alpha(), TipOverlay.DIM):
		dips += 1
	UiSound.asked.clear()
	o.show_card(_card(&"action", &"target"), b_t, false)
	t.check(o.is_up() and is_equal_approx(o.dim_alpha(), TipOverlay.DIM) and o.animating(), "glide: a card inside HOLD glides: the dim stays, animating")
	for i in 6:
		o.advance(0.025)
		if not is_equal_approx(o.dim_alpha(), TipOverlay.DIM):
			dips += 1
	var g := o.hole_drawn()
	t.check(g != ha and g != hb and g.position.x > ha.position.x and g.position.x < hb.position.x, "glide: at +0.15 the hole lies between the old and the new (%s)" % g)
	for i in 6:
		o.advance(0.025)
		if not is_equal_approx(o.dim_alpha(), TipOverlay.DIM):
			dips += 1
	t.check(o.hole_drawn() == hb and landed[0] == 2 and dips == 0, "glide: at +0.3 on the new hole, landed once more, the dim never dipped (dips=%d)" % dips)
	t.check(UiSound.asked.count(&"ui_notice") == 1, "glide: one chime for the one landing")
	# arrow
	o.advance(0.2)
	var arrow := o.arrow_rect()
	t.check(arrow.has_area() and not arrow.intersects(o._rect) and not arrow.intersects(hb), "arrow: an action card's arrow has area, off the card and off the hole (%s)" % arrow)
	var ex := _up(t, _card(&"explain", &""), a_t)
	ex.advance(1.0)
	t.check(ex.arrow_rect() == Rect2(), "arrow: an explain card has none")
	ex.free()
	# close
	o.hide_card()
	t.check(not o.is_up(), "close: down for input at once")
	o.advance(0.08 + 0.2)
	t.check(o.dim_alpha() == 0.0 and not o.visible and not o.animating(), "close: after HOLD + CLOSE_T the dim is gone and the overlay invisible")
	o.free()
	# a close past HOLD (or one frame of 100 ms), then a card: the hole turns round, the dim never pops to 0
	var late := _up(t, _card(&"explain", &""), a_t)
	late.advance(1.0)
	late.hide_card()
	late.advance(0.15)
	late.show_card(_card(&"explain", &""), b_t, false)
	var ld := late.dim_alpha()
	t.check(ld > 0.0 and ld < TipOverlay.DIM and late.animating(), "a card after the HOLD glides on from the partly closed spotlight, dim kept (%f)" % ld)
	late.advance(0.3)
	t.check(late.hole_drawn() == hb and is_equal_approx(late.dim_alpha(), TipOverlay.DIM), "... and lands on the new hole")
	late.free()
	var big := _up(t, _card(&"explain", &""), a_t)
	big.advance(1.0)
	big.hide_card()
	big.advance(0.1)  # one frame of 100 ms: HOLD is over, the close has barely begun
	big.show_card(_card(&"explain", &""), b_t, false)
	t.check(big.dim_alpha() >= 0.85 * TipOverlay.DIM, "a 100 ms frame after hide_card still chains: the dim holds (%f)" % big.dim_alpha())
	big.free()
	# no-target cards: the dim never dips, the spotlight irises shut and open
	for pair in [[a_t, Rect2()], [Rect2(), a_t], [Rect2(), Rect2()]]:
		var nt := _up(t, _card(&"explain", &""), pair[0])
		nt.advance(1.0)
		nt.hide_card()
		nt.advance(0.03)
		UiSound.asked.clear()
		nt.show_card(_card(&"explain", &""), pair[1], false)
		var nt_dips := 0
		var shrank := false
		for i in 12:
			nt.advance(0.025)
			if not is_equal_approx(nt.dim_alpha(), TipOverlay.DIM):
				nt_dips += 1
			if i == 5 and nt.hole_drawn().has_area():
				shrank = true
		t.check(nt_dips == 0 and nt.hole_drawn() == TipOverlay.hole(pair[1]) and UiSound.asked.count(&"ui_notice") == 1,
			"glide with a missing target (%s -> %s): dim steady, ends on the target, one chime (dips=%d)" % [pair[0], pair[1], nt_dips])
		t.check(shrank == (pair[0].has_area() or pair[1].has_area()), "glide with a missing target: the hole is %s half way" % ("mid-size" if shrank else "absent"))
		nt.free()
	# the chime still owed when a block lifts before the first landing
	var ch := _up(t, _card(&"explain", &""), a_t)
	ch.advance(0.1)
	ch.suspend(true)
	ch.suspend(false)
	UiSound.asked.clear()
	ch.advance(0.4)
	t.check(UiSound.asked.has(&"ui_notice"), "suspend before landing: the chime rings at the replayed landing")
	ch.free()
	# snap: a press during the open only finishes it; the next press acts
	var s := _up(t, _card(&"explain", &""), a_t)
	var nexts := [0]
	var lands := [0]
	s.next_pressed.connect(func() -> void: nexts[0] += 1)
	s.landed.connect(func() -> void: lands[0] += 1)
	s.advance(0.1)
	t.check(s.handle(_key(KEY_ENTER)) and nexts[0] == 0, "snap: Enter during the open is swallowed and is no Next")
	t.check(not s.animating() and s.hole_drawn() == ha and lands[0] == 1 and is_equal_approx(s.dim_alpha(), TipOverlay.DIM) and s.card_alpha() == 1.0, "snap: the open is over at once, landed once")
	t.check(s.handle(_key(KEY_ENTER, true, true)) and s.handle(_key(KEY_ENTER, false)) and nexts[0] == 0, "snap: the press's echo and release are swallowed, still no Next")
	t.check(s.handle(_key(KEY_ENTER)) and nexts[0] == 1, "snap: the next press is the one Next")
	s.free()
	# a press during a glide
	var sg := _up(t, _card(&"explain", &""), a_t)
	sg.advance(1.0)
	sg.hide_card()
	sg.show_card(_card(&"explain", &""), b_t, false)
	sg.advance(0.1)
	var gn := [0]
	sg.next_pressed.connect(func() -> void: gn[0] += 1)
	var sgl := [0]
	sg.landed.connect(func() -> void: sgl[0] += 1)
	sg.handle(_click(sg._buttons()[0].get_center()))
	t.check(gn[0] == 0 and sg.hole_drawn() == hb and not sg.animating() and sgl[0] == 1, "snap: a click on Next during a glide only ends the glide, landed once, no Next")
	t.check(sg.handle(_click(sg._buttons()[0].get_center(), false)) and gn[0] == 0, "snap: the click's release is swallowed")
	sg.handle(_click(sg._buttons()[0].get_center()))
	t.check(gn[0] == 1, "snap: the next click is the one Next")
	sg.free()
	# an action card's allowed key during the open: finish only, then it acts
	var ak := _up(t, _card(&"action", &"target", [KEY_CTRL]), a_t)
	ak.advance(0.1)
	t.check(ak.handle(_key(KEY_CTRL)) and not ak.animating(), "snap: an action card's allowed key during the open only ends the open and is swallowed")
	ak.handle(_key(KEY_CTRL, false))
	t.check(not ak.handle(_key(KEY_CTRL)), "snap: the next press of the allowed key passes")
	ak.free()
	# Esc is never lost: during an action card's open it ends the open and passes to the game (pause stays reachable)
	var ae := _up(t, _card(&"action", &"all"), a_t)
	ae.advance(0.1)
	t.check(not ae.handle(_key(KEY_ESCAPE)) and not ae.animating() and ae._mode == TipOverlay.Mode.CARD, "snap: Esc during an action card's open ends it and passes to the game")
	ae.free()
	# suspend
	var su := _up(t, _card(&"explain", &""), a_t)
	su.advance(0.1)
	su.suspend(true)
	su.advance(1.0)
	t.check(not su.visible and su.is_up() and su.dim_alpha() < TipOverlay.DIM, "suspend: mid-open nothing is drawn and the clock stands")
	su.suspend(false)
	t.check(su.visible and su.dim_alpha() == 0.0 and su.animating() and su.hole_drawn() == area, "suspend: resuming restarts the open")
	su.free()
	# a moving target
	var mv := _up(t, _card(&"explain", &""), a_t)
	mv.advance(0.1)
	mv.update_target(b_t)
	mv.advance(0.1)
	mv.advance(0.2)
	t.check(mv.hole_drawn() == hb, "moving target: the open ends on the live target's hole")
	mv.free()
	# a resize mid-open ends on the live target
	var rz := _up(t, _card(&"explain", &""), a_t)
	rz.advance(0.1)
	UiScale.set_test_area(Vector2i(640, 360))
	var small_t := Rect2(200, 100, 40, 20)
	rz.update_target(small_t)
	rz.advance(0.1)
	UiScale.set_test_area(Vector2i(960, 540))
	rz.update_target(b_t)
	rz.advance(0.3)
	rz.advance(TipOverlay.RIPPLE_T)
	t.check(rz.hole_drawn() == hb and not rz.animating(), "resize and a new target mid-open: the open ends on the live hole")
	rz.free()
	# the wheel is no click; a press in the HOLD does not end the close
	var wh := _up(t, _card(&"explain", &""), a_t)
	wh.advance(0.1)
	var wev := _click(Vector2(5, 5), true, MOUSE_BUTTON_WHEEL_UP)
	wh.handle(wev)
	t.check(wh.animating() and wh.dim_alpha() < TipOverlay.DIM, "a wheel turn does not snap the open")
	wh.advance(1.0)
	wh.hide_card()
	wh.advance(0.02)
	wh.handle(_key(KEY_A))
	t.check(wh.animating() and is_equal_approx(wh.dim_alpha(), TipOverlay.DIM), "a press inside the HOLD does not end the close")
	wh.free()
	# the arrow keeps its side while it bobs, near an edge
	var edge := _up(t, _card(&"action", &"target"), Rect2(300, 24, 40, 20))
	edge.advance(1.0)
	var side := 0
	var flips := 0
	for i in 40:
		edge.advance(0.017)
		var ar := edge.arrow_rect()
		var sd := 0 if not ar.has_area() else (1 if ar.get_center().y < edge._hole.get_center().y else 2)
		if i > 0 and sd != side:
			flips += 1
		side = sd
	t.check(flips == 0, "arrow: near the top edge it keeps one side through a whole bob (flips=%d)" % flips)
	edge.free()
	# a question: the plain dim, not an animation
	var q := TipOverlay.new()
	t.root.add_child(q)
	q.show_choice("Q?", "text", "Yes", "No")
	t.check(q.choice_up() and is_equal_approx(q.dim_alpha(), TipOverlay.DIM) and not q.animating(), "show_choice: drawn at once, nothing animates")
	q.free()
	UiScale.clear_test_area()
