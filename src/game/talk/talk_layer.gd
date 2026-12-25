class_name TalkLayer
extends Control
## Town Talk on screen: a small mark over each talking group (TalkMarks), and its words in a bubble when the player zooms
## in or rests the mouse on the mark. It reads TownTalk and the camera, asks a talk for its words (open()) when they are to
## be shown, and lies under the HUD. It covers no plate and no tag, no two of its boxes lie on each other, it takes no
## click, and it redraws only when what it shows has changed. It thinks ten times a second (who gets a mark, what opens,
## what is in the way) and at once when the player changes something; in between, a frame only moves what is shown with
## the camera and the fades, and does nothing when neither changed.

## Marks on screen at most, and bubbles.
const MARKS_MAX := 14
const OPEN_MAX := 3
## The words open at this zoom and close again under the lower one, so they never flicker at the edge.
const ZOOM_OPEN := 1.15
const ZOOM_CLOSE := 1.05
## Seconds the mouse rests on a mark before it opens, and stays open after the mouse has left.
const HOVER_IN := 0.25
const HOVER_OUT := 0.4
## A bubble's words are cut into rows no wider than this, in interface units.
const WORDS_W := 118.0
## How far a bubble may slide to a side to keep off a plate or another bubble, the nearest first.
const SLIDES: Array[float] = [0.0, 16.0, -16.0, 32.0, -32.0, 52.0, -52.0]
## Seconds a mark or bubble takes to appear and to leave, and the steps its strength is drawn in.
const FADE_IN := 0.12
const FADE_OUT := 0.2
const FADE_STEPS := 8.0
## The HUD's own plates are measured again after this long (the tags are read every frame).
const PLATES_EVERY := 0.2
## Rows a line takes at most (the words are written to fit).
const ROWS_MAX := 2
## Seconds from one thought to the next when nothing asks for one sooner.
const THINK_EVERY := 0.1
## Frames' times are added up in floats: six of 1/60 are a hair under 0.1.
const _HAIR := 0.001
const FILL := {&"daily": Color("f2e8cf"), &"worry": Color("f0c868"), &"fear": Color("e8604f"), &"faith": Color("b79ae8")}
const INK := Color("1a1420")

## The kinds of thing drawn: a mark, a bubble, and the faded line before a bubble's.
enum { MARK, BUBBLE, BEFORE }

## A bubble's box: this much wider and taller than its words, its tail this far under it, a row's words this far down.
const _PAD := Vector2(8, 4)
const _TAIL := 3.0
const _BASELINE := 11.0
## The tail's tip stands this far over the top of the head.
const _OVER_HEAD := 1.0
## How far the line before is moved toward its own speaker's side.
const _ASIDE := 12.0


## One mark or bubble, shown or on its way out. It holds no person, only where one's head was, so a freed one is no matter.
class Item:
	var kind: int
	## Whose talk it is (its instance id).
	var talk: int
	## The speaker's head in world pixels, and where the box stands from the point over it on screen.
	var world: Vector2
	var offset: Vector2
	## On screen, in interface units; a bubble's tail is under it.
	var box: Rect2
	var mark: StringName
	var mood: StringName
	## A bubble's words.
	var rows := PackedStringArray()
	var strength := 0.0
	var wanted := false

	## The strength it is drawn with, in steps.
	func alpha() -> float:
		var whole := strength * (0.75 if kind == BEFORE else 1.0)
		return roundf(whole * FADE_STEPS) / FADE_STEPS


## True while a power is picked: every bubble folds back into its mark.
var folded := Callable()
## False in the intro, under pause and at the end of the night: nothing shows.
var shown := Callable()
## Times a redraw has been asked for.
var redraws := 0
## Times the HUD's own plates have been measured.
var plate_reads := 0
## Times it has thought.
var thoughts := 0

var _talk: TownTalk
var _hud: Hud
var _camera: CameraShake
## The HUD's own plates as last measured, and how long ago.
var _fixed: Array[Rect2] = []
var _fixed_age := PLATES_EVERY
var _near := false
## What the last thought was made with, and how long ago: a change to any of it asks for another at once.
var _since := THINK_EVERY
var _xf := Transform2D.IDENTITY
var _view := Vector2.ZERO
var _folding := false
## A bubble is wanted: it is held inside the screen, so a camera that moves has it placed anew.
var _boxed := false
## Something is still growing or fading.
var _fading := false
## The plates and bubbles of the last thought, which a fading item gives way to.
var _plates: Array[Rect2] = []
var _taken: Array[Rect2] = []
## [talk's instance id, kind] -> its Item.
var _items := {}
## What was drawn last, to tell whether anything changed.
var _seen: Array = []
## The marks of this frame as choose() gave them, for the mouse.
var _spots: Array = []
## Words already cut: line -> [rows, size].
var _cut := {}
## The talk the mouse rests on, how long it has, whether that opened it, and how long the mouse has been away since.
var _over: TownTalk.Talk
var _rested := 0.0
var _away := 0.0
var _hover_open := false


func setup(talk: TownTalk, hud: Hud, camera: CameraShake) -> TalkLayer:
	_talk = talk
	_hud = hud
	_camera = camera
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # the player is aiming at the town
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_since = THINK_EVERY  # a later act's Hud: look again at once
	_fixed_age = PLATES_EVERY
	return self


static func near_open(was: bool, zoom: float) -> bool:
	return zoom >= (ZOOM_CLOSE if was else ZOOM_OPEN)


## Which of `cands` ({"at": the tail's tip on screen, "topic"}) get a mark: those on screen, talk of the god's deeds and of
## what is coming before daily talk and faith, then the nearest to the middle; none whose mark would lie on a chosen one.
static func choose(cands: Array, view: Vector2, most: int) -> Array:
	var screen := Rect2(Vector2.ZERO, view)
	var order: Array = cands.filter(func(c: Dictionary) -> bool: return screen.has_point(c.at))
	var middle := view * 0.5
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var first := _plain(a.topic)
		var second := _plain(b.topic)
		if first != second:
			return second
		return middle.distance_squared_to(a.at) < middle.distance_squared_to(b.at))
	var out: Array = []
	for c: Dictionary in order:
		if out.size() >= most:
			break
		var box := _mark_box(c.at)
		if out.all(func(o: Dictionary) -> bool: return not box.intersects(_mark_box(o.at))):
			out.append(c)
	return out


static func _plain(topic: StringName) -> bool:
	return topic == &"daily" or topic == &"faith"


static func _mark_box(tip: Vector2) -> Rect2:
	return Rect2(tip - Vector2(TalkMarks.CELL.x / 2, TalkMarks.CELL.y), Vector2(TalkMarks.CELL))


## The box of a bubble whose words take `words`: over the point `tail` where its tail ends, moved sideways or down so that
## all of it is on a screen of `view`.
static func bubble(words: Vector2, tail: Vector2, view: Vector2) -> Rect2:
	var box := words.ceil() + _PAD
	var at := Vector2(tail.x - floorf(box.x * 0.5), tail.y - _TAIL - box.y).round()
	return Rect2(at.clamp(Vector2.ZERO, (view - box).max(Vector2.ZERO)), box)


## bubble(), slid to a side where it would lie on one of `plates` or `taken`; no area when no place is free. Its tail stays
## under it, over the head.
static func place(words: Vector2, tail: Vector2, view: Vector2, plates: Array[Rect2], taken: Array[Rect2]) -> Rect2:
	var box := bubble(words, tail, view)
	var reach := box.size.x * 0.5 - 8.0  # as far as the tail still hangs from the box
	for slide: float in SLIDES:
		if absf(slide) > maxf(reach, 0.0):
			continue
		var at := Rect2(Vector2(clampf(box.position.x + slide, 0.0, maxf(view.x - box.size.x, 0.0)), box.position.y), box.size)
		var full := at.grow_side(SIDE_BOTTOM, _TAIL)
		if not _meets(full, plates) and not _meets(full, taken):
			return at
	return Rect2()


## Everything on screen now, in the order it is drawn: marks, then bubbles.
func drawn() -> Array:
	var out: Array = []
	var boxes: Array = []
	for item: Item in _items.values():
		if item.alpha() > 0.0:
			(out if item.kind == MARK else boxes).append(item)
	out.append_array(boxes)
	return out


func _process(delta: float) -> void:
	advance(delta / maxf(Engine.time_scale, 0.001))  # the mouse and the fades keep real time through slow motion


## A frame: what should show, where, and how strongly. `delta` in real seconds.
func advance(delta: float) -> void:
	if not _showing():
		if is_instance_valid(_talk):
			_talk.screen = Rect2()
		_items.clear()
		_spots = []
		_since = THINK_EVERY
		_fixed_age = PLATES_EVERY
		_boxed = false
		_fading = false
		_hover_reset()
		_redraw_if_changed()
		return
	var view := _hud.view_size()
	var xf := _hud.world_xf()
	var near := near_open(_near, _camera.logical_zoom())
	var folding: bool = folded.is_valid() and folded.call()
	var moved := xf != _xf
	_since += delta
	_fixed_age += delta
	var think := _since >= THINK_EVERY - _HAIR or near != _near or folding != _folding or view != _view or (moved and _boxed)
	_near = near
	_folding = folding
	_view = view
	_xf = xf
	if think:
		_think(xf, view)
	elif not moved and not _fading:
		return
	elif moved:
		for item: Item in _items.values():
			item.box.position = _tip(xf, item.world) + item.offset
	_fade(delta, xf)
	_redraw_if_changed()


## Who gets a mark, whose words are wanted, what is in the way: the wanted items and where they stand.
func _think(xf: Transform2D, view: Vector2) -> void:
	var since := _since  # the mouse has rested, or been away, this long
	_since = 0.0
	thoughts += 1
	_talk.screen = _seen_world(xf, view)
	var cands := _candidates(xf, view)
	var plates: Array[Rect2] = []
	if not cands.is_empty() or not _items.is_empty():  # read only when there is something to keep off them
		if _fixed_age >= PLATES_EVERY - _HAIR:
			_fixed = _hud.fixed_plates()
			_fixed_age = 0.0
			plate_reads += 1
		plates = _fixed.duplicate()
		plates.append_array(_hud.tag_plates())
	cands = cands.filter(func(c: Dictionary) -> bool: return not _meets(_mark_box(c.at), plates))
	var chosen := choose(cands, view, MARKS_MAX)
	_spots = chosen
	if _folding:
		_hover_reset()
	else:
		hover(WorldView.mouse_in_view(self), since)
	for item: Item in _items.values():
		item.wanted = false
	var taken: Array[Rect2] = []  # every bubble placed, its tail with it
	var opened := {}  # talk id -> its bubble
	if not _folding:
		for c: Dictionary in _to_open(chosen, view):
			_place_bubble(c, xf, view, plates, taken, opened)
		# The lines before go in after every present line, which they give way to.
		for c: Dictionary in opened.values():
			_place_before(c, xf, view, plates, taken)
	for c: Dictionary in chosen:
		var t: TownTalk.Talk = c.talk
		if not opened.has(t.get_instance_id()) and not _meets(_mark_box(c.at), taken):
			var item := _item(t, MARK)
			_put(item, c.head, c.at, _mark_box(c.at))
			item.mark = t.mark
			item.mood = t.mood
	_plates = plates
	_taken = taken
	_boxed = not opened.is_empty()


## The world the player really sees: the screen above the slot bar, in world pixels.
func _seen_world(xf: Transform2D, view: Vector2) -> Rect2:
	var bar := _hud.slots_rect()
	var bottom := bar.position.y if bar.has_area() else view.y
	return xf.affine_inverse() * Rect2(0.0, 0.0, view.x, bottom)


func _showing() -> bool:
	return is_instance_valid(_hud) and is_instance_valid(_talk) and _hud.tag_layer_on() and (not shown.is_valid() or shown.call())


## Every talk and shout whose speaker is on screen and can be seen: {talk, topic, head (world pixels), at (the tail's tip
## on screen)}.
func _candidates(xf: Transform2D, view: Vector2) -> Array:
	var screen := Rect2(Vector2.ZERO, view)
	var out: Array = []
	for list: Array in [_talk.talks, _talk.shouts]:
		for t: TownTalk.Talk in list:
			var p: Variant = t.speaker()
			if p == null or not p.tag_drawn():
				continue
			var head: Vector2 = p.tag_top()
			var at := _tip(xf, head)
			if screen.has_point(at):
				out.append({"talk": t, "topic": t.topic, "head": head, "at": at})
	return out


static func _tip(xf: Transform2D, head: Vector2) -> Vector2:
	return (xf * head).round() - Vector2(0.0, _OVER_HEAD)


static func _meets(box: Rect2, others: Array[Rect2]) -> bool:
	for other in others:
		if box.intersects(other):
			return true
	return false


## The groups whose words are wanted: the one the mouse opened, then, close up, those nearest the middle of the screen.
func _to_open(chosen: Array, view: Vector2) -> Array:
	var out: Array = []
	if _hover_open:
		out = chosen.filter(func(c: Dictionary) -> bool: return c.talk == _over)
	if _near:
		var middle := view * 0.5
		var order := chosen.duplicate()
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return middle.distance_squared_to(a.at) < middle.distance_squared_to(b.at))
		for c: Dictionary in order:
			if out.size() >= OPEN_MAX:
				break
			if not out.has(c):
				out.append(c)
	return out


## Places `c`'s bubble, opening its talk first if need be; left as a mark when it has no words, or its bubble would cover a
## plate, a tag or a bubble placed before it. A talk is opened only once it is sure of a place, so none spends a row unseen.
func _place_bubble(c: Dictionary, xf: Transform2D, view: Vector2, plates: Array[Rect2], taken: Array[Rect2], opened: Dictionary) -> void:
	var t: TownTalk.Talk = c.talk
	if t.lines.is_empty() and not t.shout:
		if not _room_for_any(t, xf, view, plates, taken):
			return
		_talk.open(t)
	var p: Variant = t.speaker()  # opening may give the first line to another of them
	if p == null or t.text() == "":
		return
	var head: Vector2 = p.tag_top()
	var tip := _tip(xf, head)
	c.head = head  # a mark, should it come to that, is over the same one
	c.at = tip
	var cut := _words(t.text())
	var box := place(cut[1], tip, view, plates, taken)
	if not box.has_area():
		return
	taken.append(box.grow_side(SIDE_BOTTOM, _TAIL))
	var item := _item(t, BUBBLE)
	_put(item, head, tip, box)
	item.rows = cut[0]
	item.mood = t.mood
	opened[t.get_instance_id()] = {"talk": t, "box": box, "head": head, "at": tip}


## Whether the largest bubble would fit over any of them: its words are not known before it is opened, nor who says them.
func _room_for_any(t: TownTalk.Talk, xf: Transform2D, view: Vector2, plates: Array[Rect2], taken: Array[Rect2]) -> bool:
	for one: Variant in t.people:
		if not is_instance_valid(one):
			return false
		if not place(Vector2(WORDS_W, UiTheme.LINE_S * ROWS_MAX), _tip(xf, one.tag_top()), view, plates, taken).has_area():
			return false
	return true


## The line before, right above the present one and a little to its own speaker's side; left out where it would cover
## something or leave the top of the screen.
func _place_before(c: Dictionary, xf: Transform2D, view: Vector2, plates: Array[Rect2], taken: Array[Rect2]) -> void:
	var t: TownTalk.Talk = c.talk
	var p: Variant = t.speaker_before()
	if p == null or t.before() == "":
		return
	var cut := _words(t.before())
	var box := Rect2(Vector2.ZERO, (cut[1] as Vector2).ceil() + _PAD)
	var present: Rect2 = c.box
	var side := signf(_tip(xf, p.tag_top()).x - (c.at as Vector2).x)
	var x := roundf(present.get_center().x - box.size.x * 0.5) + side * _ASIDE
	box.position = Vector2(clampf(x, 0.0, maxf(view.x - box.size.x, 0.0)), present.position.y - 1.0 - box.size.y)
	if box.position.y < 0.0 or _meets(box, plates) or _meets(box, taken):
		return
	taken.append(box)
	var item := _item(t, BEFORE)
	_put(item, c.head, c.at, box)
	item.rows = cut[0]
	item.mood = t.mood


func _words(line: String) -> Array:
	if not _cut.has(line):
		var rows := UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S)
		var wide := 0.0
		for row in rows:
			wide = maxf(wide, UiTheme.width(row, UiTheme.TEXT_S))
		_cut[line] = [rows, Vector2(wide, UiTheme.LINE_S * rows.size())]
	return _cut[line]


func _item(t: TownTalk.Talk, kind: int) -> Item:
	var key := [t.get_instance_id(), kind]
	if not _items.has(key):
		var item := Item.new()
		item.kind = kind
		item.talk = t.get_instance_id()
		_items[key] = item
	return _items[key]


static func _put(item: Item, head: Vector2, tip: Vector2, box: Rect2) -> void:
	item.world = head
	item.offset = box.position - tip
	item.box = box
	item.wanted = true


## Every frame's share of the fades. Those wanted grow stronger; the others follow the camera while they fade, and go at once when they would lie on a plate
## or on something now shown. A closing bubble may fade over its own talk's mark, which comes in under it.
func _fade(delta: float, xf: Transform2D) -> void:
	_fading = false
	var marks: Array = []  # the wanted ones
	for item: Item in _items.values():
		if item.wanted and item.kind == MARK:
			marks.append(item)
	for key: Array in _items.keys():
		var item: Item = _items[key]
		if item.wanted:
			item.strength = minf(item.strength + delta / FADE_IN, 1.0)
			_fading = _fading or item.strength < 1.0
			continue
		item.strength = maxf(item.strength - delta / FADE_OUT, 0.0)
		item.box.position = _tip(xf, item.world) + item.offset
		var covers := marks.any(func(m: Item) -> bool: return (item.kind == MARK or m.talk != item.talk) and m.box.intersects(item.box))
		if item.strength <= 0.0 or covers or _meets(item.box, _plates) or _meets(item.box, _taken):
			_items.erase(key)
		else:
			_fading = true


## Rests the mouse on a mark to open it, at any zoom: HOVER_IN to open, HOVER_OUT after leaving to close. The open one's
## words are part of its place. Gone with its talk: the next starts from nothing.
func hover(point: Vector2, delta: float) -> void:
	var under: TownTalk.Talk = null
	var still := false  # the mouse is on the one it was on
	var there := false  # that one is still shown
	for c: Dictionary in _spots:
		var t: TownTalk.Talk = c.talk
		var on := _mark_box(c.at).has_point(point)
		if t == _over:
			there = true
			var words: Item = _items.get([t.get_instance_id(), BUBBLE])
			still = on or (_hover_open and words != null and words.box.grow_side(SIDE_BOTTOM, _TAIL).has_point(point))
		if on:
			under = t
	# Another's words hide what is under them: a mark there cannot be rested on.
	if under != null and under != _over and _items.values().any(func(i: Item) -> bool:
			return i.wanted and i.kind != MARK and i.talk != under.get_instance_id() and i.box.has_point(point)):
		under = null
	if _over != null and not there:
		_hover_reset()
	elif _hover_open:
		_away = 0.0 if still else _away + delta
		if _away >= HOVER_OUT:
			_hover_reset()
	else:
		if not still:
			_over = under
			_rested = 0.0
		if _over != null:
			_rested += delta
			_hover_open = _rested >= HOVER_IN


func _hover_reset() -> void:
	_over = null
	_rested = 0.0
	_away = 0.0
	_hover_open = false


func _redraw_if_changed() -> void:
	var now: Array = []
	for item: Item in drawn():
		now.append([item.kind, item.mark, item.mood, item.box, item.rows, item.alpha()])
	if now != _seen:
		_seen = now
		redraws += 1
		queue_redraw()


## Marks and boxes first, all from the one atlas, then every word: two batches however many there are.
func _draw() -> void:
	var items := drawn()
	var atlas := TalkMarks.atlas()
	for item: Item in items:
		if item.kind == MARK:
			draw_texture_rect_region(atlas, item.box, TalkMarks.region(item.mark, item.mood), Color(1, 1, 1, item.alpha()))
	for item: Item in items:
		if item.kind != MARK:
			_draw_box(atlas, item)
	for item: Item in items:
		if item.kind != MARK:
			for i in item.rows.size():
				UiTheme.text(self, item.box.position + Vector2(_PAD.x * 0.5, _BASELINE + UiTheme.LINE_S * i), item.rows[i],
					UiTheme.TEXT_S, Color(INK, item.alpha()), 0.0)


## A bubble's box as the marks' are drawn, as [rect, whether it is the dark edge]: flat, a one-unit edge, cut corners,
## and with `tail` the marks' small stepped tail, its tip in the column `tip`. No two pieces overlap, so a faded one is
## faded evenly.
static func box_pieces(box: Rect2, tip: float, tail: bool) -> Array:
	var x := box.position.x
	var y := box.position.y
	var w := box.size.x
	var h := box.size.y
	var bottom := y + h - 1.0
	var out: Array = [[Rect2(x + 1, y, w - 2, 1), true], [Rect2(x, y + 1, 1, h - 2), true], [Rect2(x + w - 1, y + 1, 1, h - 2), true]]
	for corner: Vector2 in [Vector2(x + 1, y + 1), Vector2(x + w - 2, y + 1), Vector2(x + 1, bottom - 1), Vector2(x + w - 2, bottom - 1)]:
		out.append([Rect2(corner, Vector2.ONE), true])
	out.append_array([[Rect2(x + 2, y + 1, w - 4, 1), false], [Rect2(x + 1, y + 2, w - 2, h - 4), false],
		[Rect2(x + 2, bottom - 1, w - 4, 1), false]])
	if not tail:
		out.append([Rect2(x + 1, bottom, w - 2, 1), true])
		return out
	out.append([Rect2(x + 1, bottom, tip - 2 - (x + 1), 1), true])
	out.append([Rect2(tip + 3, bottom, x + w - 1 - (tip + 3), 1), true])
	for i in 3:
		var half := 2 - i
		out.append([Rect2(tip - half, bottom + i, half * 2 + 1, 1), false])
		if i < 2:  # the edge steps in a pixel a row, two wide so that no gap opens at the steps
			out.append([Rect2(tip - half - 1, bottom + i + 1, 2, 1), true])
			out.append([Rect2(tip + half, bottom + i + 1, 2, 1), true])
	out.append([Rect2(tip - 1, bottom + 3, 3, 1), true])
	return out


## The present line's box has the tail, its column under the speaker as near as the box reaches.
func _draw_box(atlas: Texture2D, item: Item) -> void:
	var ink := Color(INK, item.alpha())
	var fill := Color(FILL[item.mood], item.alpha())
	var tip := clampf(item.box.position.x - item.offset.x, item.box.position.x + 5, item.box.end.x - 6)
	for piece: Array in box_pieces(item.box, tip, item.kind == BUBBLE):
		draw_texture_rect_region(atlas, piece[0], TalkMarks.WHITE, ink if piece[1] else fill)
