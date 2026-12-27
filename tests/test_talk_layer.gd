extends RefCounted
## Town Talk Task 4: the layer that shows talk. A mark over each group from far away, words close up or under a resting
## mouse; never on top of a plate, a tag or each other; redrawn only when something changed.

const CM := preload("res://tests/test_clear_mind.gd")
const Kit := preload("res://tests/test_tier2_groundwork.gd")
const VIEW := Vector2(640, 360)
## Daily rows of the test's own, so a bubble's size does not hang on the words in TalkText. Two rows of words each.
const ROWS: Array = [
	{"topic": &"daily", "lines": ["The granary burned with no fire near it.", "My mother says a god is angry at us."]},
]
## Far from every mark, so the mouse rests on nothing.
const AWAY := Vector2(4, 200)


static func run(t) -> void:
	await t.process_frame  # the tree is live only now: the HUD must be in it for tag_layer_on()
	_zoom(t)
	_on_screen(t)
	_slide(t)
	_choose(t)
	_atlas(t)
	_tail(t)
	_own_font(t)
	_fixed_plates_same(t)
	var w := _world(t)
	_hud_plates(t, w)
	_places(t, w)
	_near_words(t, w)
	_hover(t, w)
	_folded(t, w)
	_keep_clear(t, w)
	_apart(t, w)
	_before(t, w)
	_grief_no_before(t, w)
	_fades(t, w)
	_still(t, w)
	_hidden(t, w)
	_freed(t, w)
	_open_after_place(t, w)
	_plate_reads(t, w)
	_ten_a_second(t, w)
	_at_once(t, w)
	_panning(t, w)
	_tells_screen(t, w)
	_done(w)


static func _zoom(t) -> void:
	t.check(not TalkLayer.near_open(false, 1.10) and TalkLayer.near_open(false, 1.15), "the words open at 1.15")
	t.check(TalkLayer.near_open(true, 1.10) and not TalkLayer.near_open(true, 1.04), "and close under 1.05")


static func _on_screen(t) -> void:
	for view: Vector2 in [Vector2(640, 360), Vector2(1146, 360), Vector2(640, 480)]:
		for tail: Vector2 in [Vector2(2, 2), Vector2(view.x - 2, 4), Vector2(view.x * 0.5, view.y - 2), Vector2(3, view.y - 3)]:
			var r := TalkLayer.bubble(Vector2(118, 24), tail, view)
			t.check(Rect2(Vector2.ZERO, view).encloses(r), "a bubble at %s stays on a %s screen" % [tail, view])
	var over := TalkLayer.bubble(Vector2(100, 24), Vector2(300, 200), VIEW)
	t.check(over == Rect2(246, 169, 108, 28), "in the open it stands centred over its tail, 4 units each side (%s)" % over)


## A bubble keeps off a plate by sliding to a side, never so far that its tail no longer hangs from it.
static func _slide(t) -> void:
	var words := Vector2(100, 24)
	var tail := Vector2(300, 200)
	var none: Array[Rect2] = []
	var free := TalkLayer.bubble(words, tail, VIEW)
	t.check(TalkLayer.place(words, tail, VIEW, none, none) == free, "with room it stays over its tail")
	var left: Array[Rect2] = [Rect2(200, 150, 60, 60)]  # its edge is 14 units into the bubble
	var got := TalkLayer.place(words, tail, VIEW, left, none)
	t.check(got == Rect2(free.position + Vector2(16, 0), free.size), "a plate on its left: 16 to the right (%s)" % got)
	got = TalkLayer.place(words, tail, VIEW, none, left)
	t.check(got.position.x == free.position.x + 16.0, "the same for another bubble")
	var both: Array[Rect2] = [Rect2(200, 150, 60, 60), Rect2(340, 150, 60, 60)]
	t.check(not TalkLayer.place(words, tail, VIEW, both, none).has_area(), "between two plates there is no place")
	var short := Vector2(20, 12)
	var over: Array[Rect2] = [Rect2(280, 150, 30, 60)]
	got = TalkLayer.place(short, tail, VIEW, over, none)
	t.check(not got.has_area(), "a short one does not slide off its tail (%s)" % got)


static func _choose(t) -> void:
	var cands: Array = []
	for i in 20:
		cands.append({"at": Vector2(40 + 30 * (i % 10), 100 + 40 * (i / 10)), "topic": &"daily"})
	for i in 5:
		cands.append({"at": Vector2(-50 - 30 * i, 100), "topic": &"now"})
	var got := TalkLayer.choose(cands, VIEW, TalkLayer.MARKS_MAX)
	t.check(got.size() == 14, "no more than 14 marks (%d)" % got.size())
	var on := true
	for c: Dictionary in got:
		on = on and Rect2(Vector2.ZERO, VIEW).has_point(c.at)
	t.check(on, "none of them off the screen")
	cands.append({"at": Vector2(600, 320), "topic": &"now"})
	cands.append({"at": Vector2(40, 320), "topic": &"faith"})
	got = TalkLayer.choose(cands, VIEW, 3)
	t.check(got[0].topic == &"now", "a deed comes before daily talk that is nearer the middle (%s)" % [got[0]])
	t.check(got[1].topic == &"daily" and got[2].topic == &"daily", "a believer's talk has no such place")
	var near: Array = [{"at": Vector2(320, 180), "topic": &"daily"}, {"at": Vector2(327, 180), "topic": &"daily"},
		{"at": Vector2(335, 180), "topic": &"daily"}]
	got = TalkLayer.choose(near, VIEW, 14)
	t.check(got.size() == 2 and got[0].at.x == 320.0 and got[1].at.x == 335.0, "two marks never lie on each other (%s)" % [got])


static func _atlas(t) -> void:
	var image := TalkMarks.image()
	var seen := {}
	var marks: Array = [&"dots", &"lightning", &"fire", &"wind", &"water", &"crack", &"sick", &"skull", &"eye", &"bell",
		&"sword", &"sun", &"candle"]
	var whole := true
	var filled := true
	for mark: StringName in marks:
		for mood: StringName in TalkLayer.FILL:
			var r := TalkMarks.region(mark, mood)
			whole = whole and r.size == Vector2(TalkMarks.CELL) and Rect2(Vector2.ZERO, image.get_size()).encloses(r)
			seen[r] = true
			var count := 0
			for y in int(r.size.y):
				for x in int(r.size.x):
					if image.get_pixel(int(r.position.x) + x, int(r.position.y) + y).a > 0.0:
						count += 1
			filled = filled and count >= 12
	t.check(whole and seen.size() == marks.size() * TalkMarks.MOODS.size(), "each mark and mood has a region of its own (%d)" % seen.size())
	t.check(filled, "with a picture in it")
	var looks := true
	for look: StringName in TownTalk.LOOK_MARKS:
		looks = looks and TalkMarks.PICTURES.has(TownTalk.LOOK_MARKS[look])
	t.check(looks, "every mark TownTalk gives has a picture")
	var r := TalkMarks.region(&"dots", &"worry")
	var tip := Vector2i(r.position) + Vector2i(TalkMarks.CELL.x / 2, TalkMarks.CELL.y - 1)
	t.check(image.get_pixelv(tip).is_equal_approx(TalkLayer.INK) and image.get_pixelv(tip - Vector2i(0, 1)).is_equal_approx(TalkLayer.FILL[&"worry"]),
		"the tail ends in the bottom middle of the cell")
	t.check(TalkMarks.atlas() == TalkMarks.atlas() and TalkMarks.atlas().get_size() == Vector2(image.get_size()), "one atlas, made once")


## A bubble 15 wide with its tip in the middle is the dots' mark without its dots: the same edge, corners and tail.
static func _tail(t) -> void:
	var cell := TalkMarks.region(&"dots", &"daily")
	var mark := TalkMarks.image().get_region(Rect2i(cell))
	var painted := Image.create_empty(TalkMarks.CELL.x, TalkMarks.CELL.y, false, Image.FORMAT_RGBA8)
	var twice := 0
	for piece: Array in TalkLayer.box_pieces(Rect2(0, 4, 15, 9), 7.0, true):
		var r := Rect2i(piece[0])
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if painted.get_pixel(x, y).a > 0.0:
					twice += 1
				painted.set_pixel(x, y, TalkLayer.INK if piece[1] else TalkLayer.FILL[&"daily"])
	var dots := Rect2i(3, 7, 8, 2)  # the mark's picture
	var wrong: Array = []
	for y in TalkMarks.CELL.y:
		for x in TalkMarks.CELL.x:
			if not dots.has_point(Vector2i(x, y)) and not painted.get_pixel(x, y).is_equal_approx(mark.get_pixel(x, y)):
				wrong.append(Vector2i(x, y))
	t.check(wrong.is_empty(), "a bubble's edge and tail are the mark's, pixel for pixel (differs at %s)" % [wrong])
	t.check(twice == 0, "and no pixel is painted twice, so a faded one is even (%d)" % twice)


## Task 9: the words have glyphs of their own, so they are one draw call. In the font the whole HUD shares, their letters
## lie on many of its textures, and two bubbles cost nine calls. The look is the same: the same face, set the same way.
static func _own_font(t) -> void:
	var shared := UiTheme.font_for(UiTheme.TEXT_S)
	var own: Font = TalkLayer.words_font()
	var a := shared.base_font as FontFile
	var b := (own as FontVariation).base_font as FontFile
	t.check(a != null and b != null and a != b, "the words' glyphs are their own")
	t.check(a.antialiasing == b.antialiasing and a.hinting == b.hinting and a.subpixel_positioning == b.subpixel_positioning,
		"set as the shared ones are")
	var line := "She sat with my mother all winter. 1:30?"
	var size := UiTheme.px(UiTheme.TEXT_S)
	t.check(own.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size) == shared.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size),
		"and as wide")
	t.check(TalkLayer.words_font() == own, "made once")


## Task 9: fixed_plates() measures what several plates share once; what it gives back is what each plate says by itself.
static func _fixed_plates_same(t) -> void:
	var def := TierBook.board("crowns_bread")
	var s := Kit.world(def)
	var descent := Descent.new().setup(def, 7)
	descent.attach(s.rules, s.d)
	var hud := Hud.new().setup(s.rules, s.crowd, s.town, null)
	for state in 4:
		Hud.details = state % 2 == 0
		s.rules.main_done = state >= 2
		var live: Array[Rect2] = hud.overlay_rects()
		live.append_array([hud.events_rect(hud.view_size().x), hud.slots_rect(), hud.stack_rect(), hud.gaze_rect(), hud.info_button_rect()])
		var want := live.filter(func(r: Rect2) -> bool: return r.has_area())
		var got := hud.fixed_plates()
		t.check(Array(got) == Array(want) and hud.stack_rect().has_area(), "state %d: the same plates (%s, %s)" % [state, got, want])
		t.check(hud._frame_rows == null and hud._frame_wishes == null and hud._frame_hint == null and hud._frame_lines == null
			and hud._frame_task == null and hud._frame_events == null, "and nothing kept after")
	Hud.reset_session()
	hud.free()
	descent.release()
	Kit.done(s)


## A HUD on a 640 x 360 screen over a town, and the layer before it. The world is shown one world pixel to one unit.
static func _world(t) -> Dictionary:
	var made := CM._setup()
	var crowd: Crowd = made[0]
	var town := Town.new()
	town.build(made[1])
	var rules := Rules.new().setup(PackedStringArray(["heaven", "tsunami", "cinder", "nova"]), null, made[1], made[3], crowd, town)
	var aim := Targeting.new().setup(rules, crowd)
	var screen := Control.new()
	screen.size = VIEW
	t.root.add_child(screen)
	var view := SubViewport.new()
	t.root.add_child(view)
	var hud := Hud.new().setup(rules, crowd, town, aim)
	hud.world_viewport = view
	var talk := TownTalk.new()
	talk.rows = ROWS
	var camera := CameraShake.new()
	camera.zoom_to(0.85)
	var layer := TalkLayer.new().setup(talk, hud, camera)
	screen.add_child(layer)
	screen.add_child(hud)
	layer.set_process(false)
	hud.set_process(false)
	WorldView.test_mouse = AWAY
	return {"made": made, "screen": screen, "view": view, "hud": hud, "talk": talk, "camera": camera, "layer": layer}


## The layer tells the talk what of the world the player sees: all of the screen above the slot bar.
static func _tells_screen(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var hud: Hud = w.hud
	var talk: TownTalk = w.talk
	layer.advance(1.0)
	var above := Rect2(Vector2.ZERO, Vector2(VIEW.x, hud.slots_rect().position.y))
	t.check(hud.slots_rect().has_area() and talk.screen.is_equal_approx(hud.world_xf().affine_inverse() * above),
		"the world above the slot bar (%s)" % talk.screen)
	layer.shown = func() -> bool: return false
	layer.advance(1.0)
	t.check(not talk.screen.has_area(), "hidden, it says nothing of the screen")
	layer.shown = Callable()


static func _done(w: Dictionary) -> void:
	WorldView.test_mouse = Vector2.INF
	var talk: TownTalk = w.talk
	talk.talks.clear()
	talk.shouts.clear()
	talk.free()
	(w.screen as Node).free()
	(w.view as Node).free()
	(w.camera as Node).free()
	CM._done(w.made)


## Stands `p` so that a mark's tail over its head would be at `tip`.
static func _stand(p: Person, tip: Vector2) -> void:
	p.position = Vector2.ZERO
	p._draw_origin = Vector2.ZERO
	p.position = tip + Vector2(0, 1) - p.tag_top()


## A talk of two, `at` being the first speaker's tip; the other stands 7 units to the right.
static func _talk(w: Dictionary, at: Vector2, topic := &"daily") -> TownTalk.Talk:
	var talk: TownTalk = w.talk
	var crowd: Crowd = w.made[0]
	var t := TownTalk.Talk.new()
	var n: int = talk.talks.size() * 2
	for i in 2:
		var p: Person = crowd.citizens[n + i]
		_stand(p, at + Vector2(7 * i, 0))
		t.people.append(p)
		t.ids.append(p.get_instance_id())
	t.topic = topic
	t.mark = &"dots" if topic == &"daily" else &"fire"
	t.mood = &"daily" if topic == &"daily" else &"worry"
	t.facts = {"role": [], "people": 2, "solo": false, "light": &"day", "state": &"calm"}
	talk.talks.append(t)
	return t


## A fresh start: nobody talking, nothing shown, the camera at play zoom, the mouse on nothing.
static func _fresh(w: Dictionary) -> TalkLayer:
	var talk: TownTalk = w.talk
	var layer: TalkLayer = w.layer
	talk.talks.clear()
	talk.shouts.clear()
	layer.folded = Callable()
	layer.shown = Callable()
	WorldView.test_mouse = AWAY
	(w.camera as CameraShake).zoom_to(0.85)
	layer.advance(1.0)
	layer.advance(1.0)
	layer.shown = func() -> bool: return false
	layer.advance(0.001)  # a change of the shown state: the next frame thinks, however short it is
	layer.shown = Callable()
	return layer


static func _of(layer: TalkLayer, kind: int) -> Array:
	return layer.drawn().filter(func(i: TalkLayer.Item) -> bool: return i.kind == kind)


static func _hud_plates(t, w: Dictionary) -> void:
	var hud: Hud = w.hud
	var plates := hud.plates()
	var whole := true
	for r in plates:
		whole = whole and r.has_area()
	t.check(whole and plates.has(hud.slots_rect()) and plates.has(hud.clock_rect(VIEW.x)), "plates() holds the slots and the clock, nothing empty (%s)" % [plates])
	var tag := MapTag.new()
	hud._layout = [{"tag": tag, "c": Vector2(200, 200), "mode": "map", "label": Rect2(180, 180, 40, 10), "show": true},
		{"tag": tag, "c": Vector2(400, 200), "mode": "map", "label": Rect2(380, 180, 40, 10), "show": false},
		{"tag": tag, "c": Vector2(900, 200), "mode": "", "label": Rect2(880, 180, 40, 10), "show": false},
		{"tag": tag, "c": Vector2(900, 120), "mode": "arrow", "arrow": Vector2(636, 120), "dir": Vector2.RIGHT,
			"label": Rect2(580, 116, 40, 10), "show": true}]
	plates = hud.plates()
	var diamond := Rect2(Vector2(200, 200) - Vector2.ONE * tag.size, Vector2.ONE * tag.size * 2.0)
	t.check(plates.has(Rect2(180, 180, 40, 10)) and plates.has(diamond), "a tag's label and diamond are plates")
	t.check(not plates.has(Rect2(380, 180, 40, 10)) and not plates.has(Rect2(880, 180, 40, 10)), "a label that is not shown is none")
	var disc := Rect2(Vector2(631, 120) - Vector2.ONE * Hud.ARROW_PAD, Vector2.ONE * Hud.ARROW_PAD * 2.0)
	t.check(plates.has(disc) and plates.has(Rect2(580, 116, 40, 10)), "an arrow at the edge and its label are plates")
	t.check(hud.tag_plates().has(disc) and not hud.fixed_plates().has(disc) and hud.fixed_plates().has(hud.slots_rect())
		and plates.size() == hud.fixed_plates().size() + hud.tag_plates().size(), "plates() is the HUD's own and the tags'")
	t.check(hud.world_xf() == hud._world_xf(), "the world's transform has a name of its own")
	hud._layout = []


static func _places(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	layer.advance(1.0)
	var marks := _of(layer, TalkLayer.MARK)
	t.check(marks.size() == 1 and _of(layer, TalkLayer.BUBBLE).is_empty(), "far away a talk is a mark")
	t.check(marks.size() == 1 and marks[0].box == Rect2(293, 184, 15, 16), "its tail's tip over the speaker's head (%s)" % [marks[0].box if marks else null])
	t.check(talk.lines.is_empty(), "and its words are not asked for")
	var p: Person = talk.people[0]
	p.position.y += 0.4
	layer.advance(1.0)
	marks = _of(layer, TalkLayer.MARK)
	t.check(marks.size() == 1 and marks[0].box.position == marks[0].box.position.round(), "on whole units")


static func _near_words(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	for at: Vector2 in [Vector2(320, 190), Vector2(160, 190), Vector2(480, 190), Vector2(320, 300), Vector2(60, 100)]:
		_talk(w, at)
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	var bubbles := _of(layer, TalkLayer.BUBBLE)
	t.check(bubbles.size() == 3, "close up three groups open (%d)" % bubbles.size())
	t.check(_of(layer, TalkLayer.MARK).size() == 2, "the others keep their mark (%d)" % _of(layer, TalkLayer.MARK).size())
	var talks: Array = (w.talk as TownTalk).talks
	t.check(not talks[0].lines.is_empty() and not talks[3].lines.is_empty() and talks[4].lines.is_empty(), "those nearest the middle of the screen")
	var two: bool = bubbles.size() == 3 and bubbles[0].rows.size() == 2
	t.check(two, "their words are cut in rows")
	if two:
		var wide := 0.0
		for row: String in bubbles[0].rows:
			wide = maxf(wide, UiTheme.width(row, UiTheme.TEXT_S))
		t.check(wide <= TalkLayer.WORDS_W and bubbles[0].box.size == Vector2(ceilf(wide) + 8.0, 28.0), "as wide as the widest row (%s %s)" % [bubbles[0].box.size, wide])
	(w.camera as CameraShake).zoom_to(1.10)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 3, "they stay open at 1.10")
	(w.camera as CameraShake).zoom_to(1.0)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).is_empty() and _of(layer, TalkLayer.MARK).size() == 5, "and fold back under 1.05")
	var shout := TownTalk.Talk.new()
	var p: Person = (w.made[0] as Crowd).citizens[30]
	_stand(p, Vector2(200, 260))
	shout.shout = true
	shout.people = [p]
	shout.ids = [p.get_instance_id()]
	shout.topic = &"now"
	shout.mark = &"fire"
	shout.mood = &"fear"
	shout.lines = PackedStringArray(["Fire!"])
	(w.talk as TownTalk).shouts.append(shout)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.MARK).size() == 6, "a shout is a mark too")
	(w.camera as CameraShake).zoom_to(1.2)
	(w.talk as TownTalk).talks.clear()
	layer.advance(1.0)
	bubbles = _of(layer, TalkLayer.BUBBLE)
	t.check(bubbles.size() == 1 and bubbles[0].rows == PackedStringArray(["Fire!"]), "and close up a word")


static func _hover(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	var other := _talk(w, Vector2(100, 200))
	layer.advance(1.0)
	var on := Vector2(300, 192)
	WorldView.test_mouse = on
	# The mouse is asked about at each thought, so its times are whole thoughts: in at the second, out at the third.
	var thought := TalkLayer.THINK_EVERY
	layer.advance(thought)
	t.check(_of(layer, TalkLayer.BUBBLE).is_empty() and talk.lines.is_empty(), "0.15 s of rest opens nothing")
	layer.advance(thought)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 1 and not talk.lines.is_empty(), "0.3 s opens it, at any zoom")
	t.check(other.lines.is_empty(), "and only it")
	WorldView.test_mouse = on + Vector2(0, -20)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 1, "the mouse may move onto its words")
	WorldView.test_mouse = AWAY
	for i in 2:
		layer.advance(thought)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 1, "it stays 0.3 s after the mouse leaves")
	layer.advance(thought)
	t.check(layer.drawn().filter(func(i: TalkLayer.Item) -> bool: return i.kind == TalkLayer.BUBBLE and i.wanted).is_empty(), "and closes after 0.45 s")
	layer.advance(1.0)
	WorldView.test_mouse = on
	layer.advance(0.3)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 1, "open again")
	(w.talk as TownTalk).talks.erase(talk)
	WorldView.test_mouse = Vector2(100, 192)
	layer.advance(1.0)
	t.check(other.lines.is_empty(), "its talk gone, the next mark under the mouse does not open at once")
	layer.advance(thought)
	t.check(other.lines.is_empty(), "its rest starts from nothing")
	layer.advance(thought)
	t.check(not other.lines.is_empty(), "and opens in its own time")


static func _folded(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	layer.folded = func() -> bool: return true
	(w.camera as CameraShake).zoom_to(1.2)
	WorldView.test_mouse = Vector2(300, 192)
	layer.advance(1.0)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).is_empty() and _of(layer, TalkLayer.MARK).size() == 1, "with a power picked words are marks")
	t.check(talk.lines.is_empty(), "and a resting mouse opens nothing")
	layer.folded = func() -> bool: return false
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).size() == 1, "after the cast they open again")


static func _keep_clear(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var hud: Hud = w.hud
	var clock := hud.clock_rect(VIEW.x)
	_talk(w, Vector2(320, clock.end.y + 18.0))
	_talk(w, Vector2(hud.slots_rect().get_center()))
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BUBBLE).is_empty(), "a bubble that would cover a plate is not drawn")
	t.check((w.talk as TownTalk).talks[0].lines.is_empty(), "and its talk has spent no words on it")
	var marks := _of(layer, TalkLayer.MARK)
	t.check(marks.size() == 1 and not marks[0].box.intersects(clock), "it is drawn as its mark; a mark on a plate is not drawn (%d)" % marks.size())


static func _apart(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var a := _talk(w, Vector2(320, 190))
	var b := _talk(w, Vector2(350, 190))
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	var bubbles := _of(layer, TalkLayer.BUBBLE)
	t.check(bubbles.size() == 1, "two bubbles never lie on each other (%d)" % bubbles.size())
	t.check(_of(layer, TalkLayer.MARK).is_empty(), "and a mark under a bubble is not drawn")
	t.check(not a.lines.is_empty() and b.lines.is_empty(), "only the one with a bubble was opened")
	var first: TalkLayer.Item = _of(layer, TalkLayer.BUBBLE)[0]
	var box := first.box
	WorldView.test_mouse = Vector2(350, 180)  # where the hidden mark is, under the other's words
	layer.advance(1.0)
	layer.advance(1.0)
	var after := _of(layer, TalkLayer.BUBBLE)
	t.check(box.has_point(Vector2(350, 180)) and after.size() == 1 and after[0].box == box,
		"a mark hidden under another's words is not opened through them")


static func _before(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(320, 190))
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BEFORE).is_empty(), "the first line has none before it")
	talk.line = 1
	layer.advance(1.0)
	var now := _of(layer, TalkLayer.BUBBLE)
	var before := _of(layer, TalkLayer.BEFORE)
	t.check(now.size() == 1 and before.size() == 1, "the line before stays")
	if now.size() == 1 and before.size() == 1:
		var p: TalkLayer.Item = now[0]
		var b: TalkLayer.Item = before[0]
		t.check(b.box.end.y == p.box.position.y - 1.0, "right above the present one (%s %s)" % [b.box, p.box])
		t.check(b.box.get_center().x - p.box.get_center().x <= -11.0, "to the side its speaker stands on: the first spoke, on the left")
		t.check(b.alpha() == 0.75 and p.alpha() == 1.0, "at three quarters of its strength (%s)" % b.alpha())
		t.check(b.rows == UiTheme.wrap(ROWS[0].lines[0], TalkLayer.WORDS_W, UiTheme.TEXT_S), "with its own words")
	var p0: Person = talk.people[0]
	var p1: Person = talk.people[1]
	var clock := (w.hud as Hud).clock_rect(VIEW.x)
	for at: Vector2 in [Vector2(450, 40), Vector2(clock.get_center().x, clock.end.y + 35.0)]:
		_stand(p0, at)
		_stand(p1, at + Vector2(7, 0))
		layer.advance(1.0)
		layer.advance(1.0)
		t.check(_of(layer, TalkLayer.BUBBLE).size() == 1 and _of(layer, TalkLayer.BEFORE).is_empty(),
			"left out where it would leave the screen or cover a plate, the present line stays (%s)" % at)


## Grief's scenes show no line before, out loud or at a mark; a mission's still do.
static func _grief_no_before(t, w: Dictionary) -> void:
	var talk: TownTalk = w.talk
	var crowd: Crowd = w.made[0]
	for how: String in ["mission loud", "grief loud", "grief mark"]:
		_fresh(w)
		(w.camera as CameraShake).zoom_to(1.2)
		var mission := MissionTalk.new()
		var grief := Grief.new()
		var layer := TalkLayer.new().setup(talk, w.hud, w.camera, mission, grief)
		(w.screen as Node).add_child(layer)
		layer.set_process(false)
		var s := MissionTalk.Scene.new()
		for i in 2:
			var p: Person = crowd.citizens[20 + i]
			_stand(p, Vector2(300 + 40 * i, 190))
			s.people.append(p)
			s.ids.append(p.get_instance_id())
		var topic := &"preach" if how == "mission loud" else &"grief"
		s.row = {"kind": topic, "say": [["mourner", "", {}]]}
		s.topic = topic
		s.mark = &"tear"
		s.mood = &"sorrow"
		s.roles = [&"mourner", &"comforter"]
		s.places = [Vector2.INF, Vector2.INF]
		s.keys = ["mourner", "comforter"]
		s.lines = PackedStringArray(["Oh, Ana.", "I am here."])
		s.by = [0, 1]
		s.says = [0, 0]
		s.line = 1
		if how == "mission loud":
			mission.loud = s
		elif how == "grief loud":
			grief.loud = s
		else:
			grief.marks = [s]
		layer.advance(1.0)
		layer.advance(1.0)
		t.check(_of(layer, TalkLayer.BUBBLE).size() == 1, "%s: the present line shows" % how)
		t.check(_of(layer, TalkLayer.BEFORE).size() == (1 if how == "mission loud" else 0), "%s: the line before" % how)
		layer.free()
		grief.free()
		mission.free()


static func _fades(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	_talk(w, Vector2(300, 200))
	layer.advance(0.06)
	var marks := _of(layer, TalkLayer.MARK)
	t.check(marks.size() == 1 and marks[0].alpha() == 0.5, "a mark appears over 0.12 s")
	layer.advance(0.06)
	t.check(_of(layer, TalkLayer.MARK)[0].alpha() == 1.0, "and is whole after it")
	var talk: TownTalk.Talk = (w.talk as TownTalk).talks[0]
	(w.talk as TownTalk).talks.clear()
	layer.advance(0.1)
	marks = _of(layer, TalkLayer.MARK)
	t.check(marks.size() == 1 and marks[0].alpha() == 0.5, "it leaves over 0.2 s")
	layer.advance(0.11)
	t.check(layer.drawn().is_empty(), "and is gone")
	(w.talk as TownTalk).talks.append(talk)
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	(w.camera as CameraShake).zoom_to(0.85)
	layer.advance(0.1)
	var bubbles := _of(layer, TalkLayer.BUBBLE)
	t.check(bubbles.size() == 1 and bubbles[0].alpha() == 0.5 and _of(layer, TalkLayer.MARK).size() == 1,
		"a closing bubble fades while its mark comes back under it")


static func _still(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	_talk(w, Vector2(300, 200))
	layer.advance(1.0)
	var redraws := layer.redraws
	layer.advance(0.016)
	layer.advance(0.016)
	t.check(layer.redraws == redraws, "two frames with nothing changed ask for no redraw")
	var p: Person = (w.talk as TownTalk).talks[0].people[0]
	p.position.x += 3.0
	layer.advance(0.1)
	layer.advance(0.1)
	t.check(layer.redraws == redraws + 1, "a mark that moved asks for one")
	t.check(layer.mouse_filter == Control.MOUSE_FILTER_IGNORE, "the layer leaves the mouse alone")


static func _hidden(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	layer.advance(1.0)
	layer.shown = func() -> bool: return false
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(0.01)
	t.check(layer.drawn().is_empty() and talk.lines.is_empty(), "in the intro, under pause and at the end nothing shows, at once")
	layer.shown = Callable()
	(w.hud as Hud).set_pause_hidden(true)
	layer.advance(1.0)
	t.check(layer.drawn().is_empty(), "nor while the tags are hidden")
	(w.hud as Hud).set_pause_hidden(false)
	layer.advance(1.0)
	t.check(layer.drawn().size() == 1, "and back")


static func _freed(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	talk.line = 1
	layer.advance(1.0)
	var crowd: Crowd = w.made[0]
	var p: Person = talk.people[0]
	crowd.citizens.erase(p)
	p.free()  # the one who spoke before
	layer.advance(1.0)
	t.check(_of(layer, TalkLayer.BEFORE).is_empty(), "a freed speaker's old line goes")
	var q: Person = talk.people[1]
	crowd.citizens.erase(q)
	q.free()  # the one speaking
	layer.advance(1.0)
	layer.advance(1.0)
	t.check(layer.drawn().is_empty(), "and a talk whose speaker is freed shows nothing")


## A talk is opened only when it is sure of its bubble: a refused one spends no row, and its mark stays where it was
## even when its row would have had the other one speak first.
static func _open_after_place(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var talk: TownTalk = w.talk
	talk.rows = [{"topic": &"daily", "by": [1, 0], "lines": ["Fine.", "Yes."]}]
	var clock := (w.hud as Hud).clock_rect(VIEW.x)
	var t1 := _talk(w, Vector2(clock.get_center().x, clock.end.y + 18.0))
	layer.advance(1.0)
	var mark: Rect2 = _of(layer, TalkLayer.MARK)[0].box
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	var marks := _of(layer, TalkLayer.MARK)
	t.check(t1.lines.is_empty() and marks.size() == 1 and marks[0].box == mark, "refused: no row spent, no jump of the mark")
	var p0: Person = t1.people[0]
	var p1: Person = t1.people[1]
	_stand(p0, Vector2(320, 200))
	_stand(p1, Vector2(327, 200))
	layer.advance(1.0)
	var bubbles := _of(layer, TalkLayer.BUBBLE)
	t.check(t1.speaker() == p1 and bubbles.size() == 1 and absf(bubbles[0].box.get_center().x - 327.0) <= 0.5,
		"placed: it opens, over whoever speaks (%s)" % [bubbles[0].box if bubbles else null])
	talk.rows = ROWS


## The HUD's own plates are measured a few times a second, the tags every frame.
static func _plate_reads(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	var hud: Hud = w.hud
	_talk(w, Vector2(300, 200))
	layer.advance(1.0)
	var reads := layer.plate_reads
	var tag := MapTag.new()
	hud._layout = [{"tag": tag, "c": Vector2(300, 192), "mode": "map", "label": Rect2(), "show": false}]
	layer.advance(TalkLayer.THINK_EVERY)
	t.check(_of(layer, TalkLayer.MARK).is_empty(), "a tag is kept clear of at the next thought")
	t.check(layer.plate_reads == reads, "the HUD's own not measured again so soon")
	hud._layout = []
	layer.advance(TalkLayer.PLATES_EVERY)
	t.check(layer.plate_reads == reads + 1, "and measured again after it")


## The layer thinks ten times a second; a still picture in between costs nothing and asks for nothing.
static func _ten_a_second(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	_talk(w, Vector2(300, 200))
	for i in 30:
		layer.advance(1.0 / 60.0)
	var thoughts := layer.thoughts
	var redraws := layer.redraws
	for i in 60:
		layer.advance(1.0 / 60.0)
	var due := roundi(1.0 / TalkLayer.THINK_EVERY)
	t.check(absi(layer.thoughts - thoughts - due) <= 1, "a second of a still picture takes %d thoughts (%d)" % [due, layer.thoughts - thoughts])
	t.check(layer.redraws == redraws, "and no redraw")
	layer = _fresh(w)
	_talk(w, Vector2(300, 200))
	var steps: Array = []
	for i in 8:
		layer.advance(1.0 / 60.0)
		steps.append(_of(layer, TalkLayer.MARK)[0].alpha())
	t.check(steps[0] < steps[1] and steps[1] < steps[2] and steps[7] == 1.0, "a fade moves every frame, thought or not (%s)" % [steps])
	(w.talk as TownTalk).talks.clear()
	for i in 30:
		layer.advance(1.0 / 60.0)
	t.check(layer.drawn().is_empty() and layer._items.is_empty(), "and what has faded out goes")


## What the player does is answered on the next frame.
static func _at_once(t, w: Dictionary) -> void:
	var layer := _fresh(w)
	_talk(w, Vector2(300, 200))
	layer.advance(1.0)
	var thoughts := layer.thoughts
	layer.advance(0.001)
	t.check(layer.thoughts == thoughts, "a short frame with nothing new does not think")
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(0.001)
	var opened: bool = not (w.talk as TownTalk).talks[0].lines.is_empty()
	t.check(layer.thoughts == thoughts + 1 and opened, "the zoom crossing ZOOM_OPEN: at once, its words asked for")
	layer.folded = func() -> bool: return true
	layer.advance(0.001)
	t.check(layer.thoughts == thoughts + 2, "a power picked: at once")
	layer.folded = Callable()
	layer.advance(0.001)
	t.check(layer.thoughts == thoughts + 3, "and let go")
	(w.screen as Control).size = Vector2(700, 360)
	layer.advance(0.001)
	t.check(layer.thoughts == thoughts + 4, "the view's size changed: at once")
	(w.screen as Control).size = VIEW
	layer.advance(0.001)


## Between thoughts the marks go with the camera; a bubble, held inside the screen, is placed anew.
static func _panning(t, w: Dictionary) -> void:
	var view: SubViewport = w.view
	var layer := _fresh(w)
	var talk := _talk(w, Vector2(300, 200))
	for i in 30:
		layer.advance(1.0 / 60.0)
	var thoughts := layer.thoughts
	var over := true
	for i in 60:
		view.canvas_transform = Transform2D(0.0, Vector2(-i - 1, 0))
		layer.advance(1.0 / 60.0)
		var marks := _of(layer, TalkLayer.MARK)
		var p: Person = talk.people[0]
		var tip := (view.canvas_transform * p.tag_top()).round() - Vector2(0, 1)
		over = over and marks.size() == 1 and marks[0].box == Rect2(tip - Vector2(7, 16), Vector2(15, 16))
	t.check(over, "a panning camera: every frame the mark is over the head")
	t.check(absi(layer.thoughts - thoughts - roundi(1.0 / TalkLayer.THINK_EVERY)) <= 1,
		"with no more thoughts than a still one (%d)" % (layer.thoughts - thoughts))
	view.canvas_transform = Transform2D.IDENTITY
	layer = _fresh(w)
	_talk(w, Vector2(90, 200))
	(w.camera as CameraShake).zoom_to(1.2)
	layer.advance(1.0)
	var inside := true
	var held := false
	for i in 70:
		view.canvas_transform = Transform2D(0.0, Vector2(-i - 1, 0))
		layer.advance(1.0 / 60.0)
		var bubbles := _of(layer, TalkLayer.BUBBLE)
		inside = inside and bubbles.size() == 1 and Rect2(Vector2.ZERO, VIEW).encloses(bubbles[0].box)
		held = held or (bubbles.size() == 1 and bubbles[0].box.position.x == 0.0)
	t.check(inside and held, "near: a bubble at the screen's edge stays inside it on every frame")
	view.canvas_transform = Transform2D.IDENTITY
