class_name TalkLayer
extends Control
## Town Talk on screen: a small mark over each talking group (TalkMarks), and its words in a bubble when the player zooms
## in or rests the mouse on the mark. It reads TownTalk and the camera, asks a talk for its words (open()) when they are to
## be shown, and lies under the HUD. It covers no plate and no tag, no two of its boxes lie on each other, it takes no
## click, and it redraws only when what it shows has changed. It thinks about seven times a second (who gets a mark, what
## opens, what is in the way) and at once when the player changes something, a written line is said or ends, or a box the
## camera has carried meets a plate or leaves the screen; in between, a frame only moves what is shown with the camera and the fades, and does nothing when
## neither changed.
##
## Mission Talk's written scenes are shown here too. The one said out loud is placed first (TalkPlace.loud(), over the
## speaker's tag) and follows its speaker every frame; Town Talk gives way to it. A quiet scene is a mark over its first
## speaker that opens as a group's does, and a scene waiting off the screen is a mark beside the HUD's edge arrow.
##
## Grief's scenes are of the same kind. Its cry or weeping out loud is placed right after the mission's, and while both
## are on the screen neither shows the line before. Its tear marks are quiet scenes behind the mission's own and before Town Talk's;
## one with nothing said is only its mark.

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
const PLATES_EVERY := 0.4
## Rows a line takes at most (the words are written to fit).
const ROWS_MAX := 2
## The words said out loud open at this zoom and fold under the lower one.
const LOUD_ZOOM := 0.70
const LOUD_ZOOM_CLOSE := 0.65
## Seconds from one thought to the next when nothing asks for one sooner.
const THINK_EVERY := 0.15
## The head of a speaker with no body stands this far over its ground point, in world pixels.
const _VOICE_HIGH := 16.0
## Frames' times are added up in floats: nine of 1/60 are a hair under 0.15.
const _HAIR := 0.001
const FILL := {&"daily": Color("f2e8cf"), &"worry": Color("f0c868"), &"fear": Color("e8604f"), &"faith": Color("b79ae8"),
	&"sorrow": Color("9cc4e8"), &"anger": Color("f0924a"), &"law": Color("d8dce4")}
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
	## Wanted at the thought before: what hides a mark from the mouse.
	var stood := false
	## A tail under the box, and the length of the stem under that.
	var tail := false
	var stem := 0.0
	## Of the scene said out loud.
	var loud := false
	## Of a written scene, to follow its speaker: the person's instance id, or a voice's ground place.
	var who := 0
	var voice := Vector2.INF
	## Beside an edge arrow: it stands on the screen, not in the town.
	var pinned := false
	## Of a written scene: where its speaker stood (tag_top(), or the voice's place) when the box was last put by him.
	var top := Vector2.INF
	## Of a mark beside an edge arrow: whose arrow (a person's instance id, or a place), where that stood when the mark
	## was placed, and where the mark stood then.
	var called := 0
	var called_at := Vector2.INF
	var arrow := Vector2.ZERO
	var home := Vector2.ZERO
	## A loud bubble's place (TalkPlace.loud()'s "at"), and whose it was.
	var at := Vector2.INF
	var sayer: Variant = null

	## The strength it is drawn with, in steps.
	func alpha() -> float:
		var whole := strength * (0.75 if kind == BEFORE else 1.0)
		return roundf(whole * FADE_STEPS) / FADE_STEPS


## True while a power is picked: every bubble folds back into its mark.
var folded := Callable()
## False in the intro, under pause and at the end of the night: nothing shows.
var shown := Callable()
## True while the night ends and its last line stands: then only the mission talk's `loud` is drawn -- no marks, no quiet
## words, no edge marks, no Town Talk -- whatever `shown` says.
var last_words := Callable()
## Times a redraw has been asked for.
var redraws := 0
## Times the HUD's own plates have been measured.
var plate_reads := 0
## Times it has thought.
var thoughts := 0

var _talk: TownTalk
var _hud: Hud
var _camera: CameraShake
var _mission: MissionTalk
## The zoom is close enough for words out loud.
var _readable := false
## The night is ending (last_words).
var _last := false
## The HUD's own plates as last measured, and how long ago.
var _fixed: Array[Rect2] = []
var _fixed_age := PLATES_EVERY
var _near := false
## What the last thought was made with, and how long ago: a change to any of it asks for another at once.
var _since := THINK_EVERY
var _xf := Transform2D.IDENTITY
var _view := Vector2.ZERO
var _folding := false
## MissionTalk.spoken as the last thought saw it.
var _spoken := 0
var _grief: Grief
## Grief.spoken as the last thought saw it.
var _grief_spoken := 0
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
## The words' own font, by lettering (words_font()).
static var _fonts := {}
## Words already cut: line -> [rows, size].
var _cut := {}
## The talk the mouse rests on, how long it has, whether that opened it, and how long the mouse has been away since.
var _over: TownTalk.Talk
var _rested := 0.0
var _away := 0.0
var _hover_open := false


func setup(talk: TownTalk, hud: Hud, camera: CameraShake, mission: MissionTalk = null, grief: Grief = null) -> TalkLayer:
	_talk = talk
	_mission = mission
	_grief = grief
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


## Everything on screen now, in the order it is drawn: marks, then the lines before (the stem of one said out loud passes
## under the present bubble), then the bubbles.
func drawn() -> Array:
	var out: Array = []
	var boxes: Array = []
	for item: Item in _items.values():
		if item.alpha() > 0.0:
			if item.kind == MARK:
				out.append(item)
			elif item.kind == BEFORE:
				boxes.push_front(item)
			else:
				boxes.append(item)
	out.append_array(boxes)
	return out


func _process(delta: float) -> void:
	advance(delta / maxf(Engine.time_scale, 0.001))  # the mouse and the fades keep real time through slow motion


## Tells the mission talk what the player sees this moment, for a line that begins before the next thought.
func look() -> void:
	if is_instance_valid(_mission) and is_instance_valid(_hud):
		_mission.screen = _seen_world(_hud.world_xf(), _hud.view_size())


## A frame: what should show, where, and how strongly. `delta` in real seconds.
func advance(delta: float) -> void:
	var last: bool = last_words.is_valid() and last_words.call()
	if last != _last:
		_last = last
		_items.clear()  # nothing of the night stands beside its last line
		_spots = []
		_hover_reset()
		_since = THINK_EVERY
	if not _showing():
		if is_instance_valid(_talk):
			_talk.screen = Rect2()
		if is_instance_valid(_mission):
			_mission.screen = Rect2()
			_mission.readable = false  # unseen, a scene waits
		if is_instance_valid(_grief):
			_grief.screen = Rect2()
		_items.clear()
		_spots = []
		_since = THINK_EVERY
		_fixed_age = PLATES_EVERY
		_fading = false
		_hover_reset()
		_redraw_if_changed()
		return
	var view := _hud.view_size()
	var xf := _hud.world_xf()
	var near := near_open(_near, _camera.logical_zoom())
	var folding: bool = folded.is_valid() and folded.call()
	var readable := _camera.logical_zoom() >= (LOUD_ZOOM_CLOSE if _readable else LOUD_ZOOM) - 0.0001
	var moved := xf != _xf
	var rescaled := xf.get_scale() != _xf.get_scale()
	_since += delta
	_fixed_age += delta
	var think := _since >= THINK_EVERY - _HAIR or near != _near or folding != _folding or view != _view \
		or (is_instance_valid(_mission) and (readable != _readable or _mission.spoken != _spoken)) \
		or (is_instance_valid(_grief) and (readable != _readable or _grief.spoken != _grief_spoken))
	_readable = readable
	_near = near
	_folding = folding
	_view = view
	_xf = xf
	if think:
		_think(xf, view)
	else:
		if moved:
			for item: Item in _items.values():
				if not item.pinned:
					item.box.position = _tip(xf, item.world) + item.offset
		var walked := _follow(xf, rescaled)
		if moved:
			_follow_calls()
		if (moved and _carried_off()) or (walked and _walked_into_a_plate(xf)):
			_think(xf, view)  # placed anew at once, not a tenth of a second on
		elif not walked and not moved and not _fading:
			return
	_fade(delta, xf)
	_redraw_if_changed()


## Who gets a mark, whose words are wanted, what is in the way: the wanted items and where they stand. The scene said out
## loud is placed first, then grief's, then the marks by edge arrows, then the quiet scenes' marks and words (grief's
## after the mission's), then Town Talk's.
func _think(xf: Transform2D, view: Vector2) -> void:
	var since := _since  # the mouse has rested, or been away, this long
	_since = 0.0
	thoughts += 1
	var seen := _seen_world(xf, view)
	_talk.screen = Rect2() if _last else seen
	var written := is_instance_valid(_mission)
	var scene: MissionTalk.Scene = null
	var quiet: Array = []  # the main people's first
	var crowd: Array = []
	var calls: Array = []
	if written:
		_mission.screen = seen
		_mission.readable = _readable
		_mission.folded = _folding
		scene = _mission.loud
		calls = [] if _last else _mission.calling()
		for s: MissionTalk.Scene in ([] if _last else _mission.quiet):
			var c := _scene_candidate(s, xf, view)
			if not c.is_empty():
				(crowd if s.roles[0] == &"crowd" else quiet).append(c)
	var cry: MissionTalk.Scene = null
	var tears: Array = []
	if is_instance_valid(_grief):
		_grief.screen = Rect2() if _last else seen  # nothing of grief stands beside the last line
		if not _last:
			cry = _grief.loud
			for s: MissionTalk.Scene in _grief.marks:
				var c := _scene_candidate(s, xf, view)
				if not c.is_empty():
					c.grief = true
					tears.append(c)
	var cands := [] if _last else _candidates(xf, view)
	if _last:
		_fixed_age = PLATES_EVERY  # the ending's banners come and go
	var plates: Array[Rect2] = []
	# Read only when there is something to keep off them.
	if not cands.is_empty() or not _items.is_empty() or scene != null or not quiet.is_empty() or not crowd.is_empty() \
			or not calls.is_empty() or cry != null or not tears.is_empty():
		if _fixed_age >= PLATES_EVERY - _HAIR:
			_fixed = _hud.fixed_plates()
			_fixed_age = 0.0
			plate_reads += 1
		plates = _fixed.duplicate()
		# A written scene stands on its speaker's tag as it is this frame, so the tags it keeps off are too.
		plates.append_array(_hud.tag_plates(xf if scene != null or cry != null or not quiet.is_empty() or not tears.is_empty() else null))
	for item: Item in _items.values():
		item.stood = item.wanted
		item.wanted = false
	var taken: Array[Rect2] = []  # every bubble placed, its tail and stem with it, and the marks of the scenes
	var folded_to: Array[Rect2] = []  # the loud scenes' marks, when they have no words
	if scene != null:
		# The line before gives way to a cry, but only to one that is on the screen to be seen.
		var cry_seen := cry != null and not cry.lines.is_empty() and not _anchor(cry.speaker(), cry.voice, xf, view).is_empty()
		folded_to.append(_place_loud(scene, xf, view, plates, taken, not cry_seen))
		if _last:
			var said: Item = _items.get([scene.get_instance_id(), BUBBLE])
			_mission.voice_last(said != null and said.wanted)
	if cry != null:
		folded_to.append(_place_loud(cry, xf, view, plates, taken, scene == null))  # never more than two bubbles out loud
	for call: Dictionary in calls:
		_place_call(call, view, plates, taken)
	var chosen: Array = []
	for list: Array in [quiet, crowd, tears, cands]:
		_add(chosen, list.filter(func(c: Dictionary) -> bool:
			var box := _mark_box(c.at)
			return not _meets(box, plates) and not _meets(box, taken)), view)
	_spots = chosen
	if _folding:
		_hover_reset()
	else:
		hover(WorldView.mouse_in_view(self), since)
	var opened := {}  # talk id -> its bubble
	if not _folding:
		for c: Dictionary in _to_open(chosen, view):
			_place_bubble(c, xf, view, plates, taken, opened)
		# The lines before go in after every present line, which they give way to.
		for c: Dictionary in opened.values():
			_place_before(c, xf, view, plates, taken)
	for c: Dictionary in chosen:
		var t: TownTalk.Talk = c.talk
		if t is MissionTalk.Scene and not c.has("grief") and not _mission.quiet.has(t):
			continue  # opening it found its speaker able to say nothing
		if not opened.has(t.get_instance_id()) and not _meets(_mark_box(c.at), taken):
			var item := _item(t.get_instance_id(), MARK)
			_put(item, c.head, c.at, _mark_box(c.at))
			_note(item, c)
			item.mark = t.mark
			item.mood = t.mood
	_plates = plates
	_taken = taken
	for box in folded_to:
		_taken.erase(box)  # its own closing words fade over it; others' give way to it as to every wanted mark
	if written:
		_spoken = _mission.spoken  # what was said or opened in this thought is on the screen already
	if is_instance_valid(_grief):
		_grief_spoken = _grief.spoken


## Adds to `chosen` those of `cands` that get a mark beside what is chosen, up to MARKS_MAX in all.
static func _add(chosen: Array, cands: Array, view: Vector2) -> void:
	var free := cands.filter(func(c: Dictionary) -> bool:
		var box := _mark_box(c.at)
		return chosen.all(func(o: Dictionary) -> bool: return not box.intersects(_mark_box(o.at))))
	chosen.append_array(choose(free, view, MARKS_MAX - chosen.size()))


## Where a speaker of a written scene is pointed at: {"at": the tail's tip, "head": world pixels that give it, "who",
## "voice"}. `p` is the person, or `voice` the ground place of one with no body. {} when there is nothing to point at, or
## the speaker is off the screen.
func _anchor(p: Variant, voice: Vector2, xf: Transform2D, view: Vector2) -> Dictionary:
	var head: Vector2
	var entry: Dictionary
	var who := 0
	var top := voice
	if is_instance_valid(p):
		if not p.tag_drawn():
			return {}
		who = p.get_instance_id()
		voice = Vector2.INF
		top = p.tag_top()
		head = _tip(xf, top)
		entry = _hud.tag_of(p)
	elif voice.is_finite():
		head = _tip(xf, Iso.ground_to_screen(voice) - Vector2(0.0, _VOICE_HIGH))
		entry = _hud.tag_at(voice)
	else:
		return {}
	var at := TalkPlace.tip(Hud.tag_now(entry, xf), head)
	if not Rect2(Vector2.ZERO, view).has_point(at):
		return {}
	return {"at": at, "head": xf.affine_inverse() * (at + Vector2(0.0, _OVER_HEAD)), "who": who, "voice": voice,
		"top": top}


## A quiet scene's mark, over its first speaker whoever says the present line.
func _scene_candidate(s: MissionTalk.Scene, xf: Transform2D, view: Vector2) -> Dictionary:
	var c := _anchor(s.people[0], s.places[0], xf, view)
	if not c.is_empty():
		c.talk = s
		c.topic = s.topic
	return c


static func _note(item: Item, c: Dictionary) -> void:
	item.who = c.get("who", 0)
	item.voice = c.get("voice", Vector2.INF)
	item.top = c.get("top", Vector2.INF)


## A scene said out loud: its present line over its speaker, and `with_before` the line before over its own, fainter; a
## mark instead while a power is aimed, far out, or when there is no room. The mark's box, or one of no area.
func _place_loud(s: MissionTalk.Scene, xf: Transform2D, view: Vector2, plates: Array[Rect2], taken: Array[Rect2],
		with_before: bool) -> Rect2:
	if s.lines.is_empty():
		return Rect2()
	var now := _anchor(s.speaker(), s.voice, xf, view)
	if now.is_empty():
		return Rect2()
	var id := s.get_instance_id()
	if not _folding and _readable and _place_said(id, BUBBLE, s.text(), s.mood, now, view, plates, taken):
		if with_before and s.before() != "" and s.topic != &"grief":
			var before := _anchor(s.speaker_before(), s.voice_before(), xf, view)
			if not before.is_empty():
				_place_said(id, BEFORE, s.before(), s.mood_at(s.line - 1), before, view, plates, taken)
		return Rect2()
	if _last:
		return Rect2()  # no room, or too far out: the last line is words or nothing
	var box := _mark_box(now.at)
	box.position = box.position.clamp(Vector2.ZERO, (view - box.size).max(Vector2.ZERO))
	if _meets(box, plates) or _meets(box, taken):
		return Rect2()  # the second to speak out loud gives way to the first
	taken.append(box)
	var item := _item(id, MARK)
	_put(item, now.head, now.at, box)
	_note(item, now)
	item.loud = true
	item.mark = s.mark
	item.mood = s.mood
	return box


## One line out loud where TalkPlace.loud() finds room; false when it finds none.
func _place_said(id: int, kind: int, line: String, mood: StringName, c: Dictionary, view: Vector2, plates: Array[Rect2],
		taken: Array[Rect2]) -> bool:
	var cut := _words(line)
	var sayer: Variant = c.who if c.who != 0 else c.voice
	var old: Item = _items.get([id, kind])
	var last := Vector2.INF
	if old != null and typeof(old.sayer) == typeof(sayer) and old.sayer == sayer:
		last = old.at
	var found := TalkPlace.loud(cut[1], c.at, view, plates, taken, last)
	if found.is_empty():
		return false
	var box: Rect2 = found.box
	taken.append(box.grow_side(SIDE_BOTTOM, _TAIL))
	if found.stem > 0.0:
		taken.append(TalkPlace.stem_rect(box, (c.at as Vector2).x, found.stem))
	var item := _item(id, kind)
	_put(item, c.head, c.at, box)
	_note(item, c)
	item.loud = true
	item.tail = true
	item.stem = found.stem
	item.at = found.at
	item.sayer = sayer
	item.rows = cut[0]
	item.mood = mood
	return true


## A scene waiting off the screen: its mark beside the edge arrow the HUD draws for its speaker now, none without one.
func _place_call(call: Dictionary, view: Vector2, plates: Array[Rect2], taken: Array[Rect2]) -> void:
	var who: Variant = call.who
	var voice: Vector2 = call.voice
	var entry: Dictionary = {}
	if is_instance_valid(who):
		entry = _hud.tag_of(who)
	elif voice.is_finite():
		entry = _hud.tag_at(voice)
	if entry.is_empty() or String(entry.mode) != "arrow":
		return
	var box := TalkPlace.edge(entry, view, plates + taken)
	if not box.has_area():
		return
	taken.append(box)
	var key := hash(who.get_instance_id() if is_instance_valid(who) else voice)
	var item := _item(key, MARK)
	_put(item, Vector2.ZERO, box.position, box)
	item.pinned = true
	item.called = who.get_instance_id() if is_instance_valid(who) else 0
	item.called_at = voice
	item.arrow = entry.arrow
	item.home = box.position
	item.mark = call.mark
	item.mood = call.mood


## Moves what is shown of written scenes with its speaker, between thoughts, held inside the screen; true when something
## moved. One who has not stirred is not looked up again: the camera has moved his box already, unless it has `rescaled`.
func _follow(xf: Transform2D, rescaled: bool) -> bool:
	if not is_instance_valid(_mission) and not is_instance_valid(_grief):
		return false
	var moved := false
	for item: Item in _items.values():
		if not item.wanted or (item.who == 0 and not item.voice.is_finite()):
			continue
		var p: Variant = instance_from_id(item.who) if item.who != 0 else null
		var top: Vector2 = p.tag_top() if is_instance_valid(p) else item.voice
		var room := item.box.size + Vector2(0.0, _TAIL + item.stem if item.tail else 0.0)
		var most := (_view - room).max(Vector2.ZERO)
		var to := item.box.position
		if rescaled or top != item.top:
			var c := _anchor(p, item.voice, xf, _view)
			if c.is_empty():
				continue
			item.top = top
			to = (c.at + item.offset).clamp(Vector2.ZERO, most)
			item.offset = to - c.at  # the tail stays over the speaker (_draw_box())
			item.world = c.head
		else:
			to = to.clamp(Vector2.ZERO, most)
			item.offset += to - item.box.position
		if to != item.box.position:
			item.box.position = to
			moved = true
	return moved


## The marks beside edge arrows go as far as their arrows have, as the HUD last laid them out.
func _follow_calls() -> void:
	for item: Item in _items.values():
		if not item.pinned or not item.wanted:
			continue
		var who: Variant = instance_from_id(item.called) if item.called != 0 else null
		var entry: Dictionary = {}
		if is_instance_valid(who):
			entry = _hud.tag_of(who)
		elif item.called_at.is_finite():
			entry = _hud.tag_at(item.called_at)
		if not entry.is_empty() and String(entry.mode) == "arrow":
			item.box.position = (item.home + (entry.arrow as Vector2) - item.arrow).round()
		else:
			item.wanted = false  # no arrow, no mark beside it


## Whether the camera has carried a speaker or a bubble off the screen, or any box onto one of the fixed plates.
func _carried_off() -> bool:
	var screen := Rect2(Vector2.ZERO, _view)
	for item: Item in _items.values():
		if not item.wanted:
			continue
		var box := item.box.grow_side(SIDE_BOTTOM, _TAIL) if item.tail else item.box
		if (not item.pinned and not screen.has_point(item.box.position - item.offset)) \
				or (item.kind != MARK and not screen.encloses(item.box)) or _meets(box, _fixed):
			return true
	return false


## Whether a followed bubble's box or tail now lies on a plate: its speaker has walked it there.
func _walked_into_a_plate(xf: Transform2D) -> bool:
	var plates := _fixed.duplicate()
	plates.append_array(_hud.tag_plates(xf))  # the speaker's own tag has walked too
	for item: Item in _items.values():
		if item.wanted and item.kind != MARK and (item.who != 0 or item.voice.is_finite()) \
				and _meets(item.box.grow_side(SIDE_BOTTOM, _TAIL) if item.tail else item.box, plates):
			return true
	return false


## The world the player really sees: the screen above the slot bar, in world pixels.
func _seen_world(xf: Transform2D, view: Vector2) -> Rect2:
	var bar := _hud.slots_rect()
	var bottom := bar.position.y if bar.has_area() else view.y
	return xf.affine_inverse() * Rect2(0.0, 0.0, view.x, bottom)


func _showing() -> bool:
	return is_instance_valid(_hud) and is_instance_valid(_talk) and _hud.tag_layer_on() \
		and (_last or not shown.is_valid() or shown.call())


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
## A tear mark with nothing said has no words to open, and takes nobody's place.
func _to_open(chosen: Array, view: Vector2) -> Array:
	var worded := chosen.filter(func(c: Dictionary) -> bool: return not (c.has("grief") and c.talk.lines.is_empty()))
	var out: Array = []
	if _hover_open:
		out = worded.filter(func(c: Dictionary) -> bool: return c.talk == _over)
	if _near:
		var middle := view * 0.5
		var order := worded.duplicate()
		order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var first := _rank(a)
			var second := _rank(b)
			if first != second:
				return first < second
			return middle.distance_squared_to(a.at) < middle.distance_squared_to(b.at))
		for c: Dictionary in order:
			if out.size() >= OPEN_MAX:
				break
			if not out.has(c):
				out.append(c)
	return out


## Whose words open first: the mission's people, then those who grieve, then the town.
static func _rank(c: Dictionary) -> int:
	if c.has("grief"):
		return 1
	return 0 if c.talk is MissionTalk.Scene else 2


## Places `c`'s bubble, opening its talk first if need be; left as a mark when it has no words, or its bubble would cover a
## plate, a tag or a bubble placed before it. A talk is opened only once it is sure of a place, so none spends a row unseen.
func _place_bubble(c: Dictionary, xf: Transform2D, view: Vector2, plates: Array[Rect2], taken: Array[Rect2], opened: Dictionary) -> void:
	var t: TownTalk.Talk = c.talk
	var scene := t as MissionTalk.Scene
	var head: Vector2
	var tip: Vector2
	var mine := c  # the speaker of the present line
	if scene != null:
		if scene.lines.is_empty():
			if not place(Vector2(WORDS_W, UiTheme.LINE_S * ROWS_MAX), c.at, view, plates, taken).has_area():
				return
			_mission.open(scene)
		if scene.lines.is_empty():
			return
		mine = _anchor(scene.speaker(), scene.voice, xf, view)
		if mine.is_empty():
			return
		head = mine.head
		tip = mine.at
	else:
		if t.lines.is_empty() and not t.shout:
			if not _room_for_any(t, xf, view, plates, taken):
				return
			_talk.open(t)
		var p: Variant = t.speaker()  # opening may give the first line to another of them
		if p == null or t.text() == "":
			return
		head = p.tag_top()
		tip = _tip(xf, head)
		c.head = head  # a mark, should it come to that, is over the same one
		c.at = tip
	var cut := _words(t.text())
	var box := place(cut[1], tip, view, plates, taken)
	if not box.has_area():
		return
	taken.append(box.grow_side(SIDE_BOTTOM, _TAIL))
	var item := _item(t.get_instance_id(), BUBBLE)
	_put(item, head, tip, box)
	if scene != null:
		_note(item, mine)
	item.tail = true
	item.rows = cut[0]
	item.mood = t.mood
	opened[t.get_instance_id()] = {"talk": t, "box": box, "head": head, "at": tip, "who": mine.get("who", 0),
		"voice": mine.get("voice", Vector2.INF),
		"top": mine.get("top", Vector2.INF)}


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
	# Grief's scenes never show it: its bubble would lie right over the one on their knees.
	if p == null or t.before() == "" or (t is MissionTalk.Scene and t.topic == &"grief"):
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
	var item := _item(t.get_instance_id(), BEFORE)
	_put(item, c.head, c.at, box)
	if t is MissionTalk.Scene:
		_note(item, c)
	item.rows = cut[0]
	item.mood = t.mood


## A line's rows and their size, measured once. Two rows or more are about as long as each other: cut at the narrowest
## width that gives no more rows than WORDS_W does.
func _words(line: String) -> Array:
	if not _cut.has(line):
		var rows := UiTheme.wrap(line, WORDS_W, UiTheme.TEXT_S)
		if rows.size() > 1:
			var low := 1
			var high := int(WORDS_W)
			while low < high:
				var mid := (low + high) >> 1
				if UiTheme.wrap(line, mid, UiTheme.TEXT_S).size() > rows.size():
					low = mid + 1
				else:
					high = mid
			rows = UiTheme.wrap(line, low, UiTheme.TEXT_S)
		var wide := 0.0
		for row in rows:
			wide = maxf(wide, UiTheme.width(row, UiTheme.TEXT_S))
		_cut[line] = [rows, Vector2(wide, UiTheme.LINE_S * rows.size())]
	return _cut[line]


## The item of `kind` of the talk (or edge mark) `id`, kept from the last thought so that it does not fade in anew.
func _item(id: int, kind: int) -> Item:
	var key := [id, kind]
	if not _items.has(key):
		var item := Item.new()
		item.kind = kind
		item.talk = id
		_items[key] = item
	return _items[key]


static func _put(item: Item, head: Vector2, tip: Vector2, box: Rect2) -> void:
	# A grief scene goes from out loud to a quiet mark and keeps its item: whoever places it says again what it is.
	item.loud = false
	item.tail = false
	item.stem = 0.0
	item.world = head
	item.offset = box.position - tip
	item.box = box
	item.wanted = true


## Every frame's share of the fades. Those wanted grow stronger; the others follow the camera while they fade, and go at once when they would lie on a plate
## or on something now shown. A closing bubble may fade over its own talk's mark, which comes in under it.
func _fade(delta: float, xf: Transform2D) -> void:
	_fading = false
	var marks: Array = []  # the wanted ones
	var said := {}  # the scenes now out loud: the words of the one before go at once, never three bubbles
	for item: Item in _items.values():
		if item.wanted and item.kind == MARK:
			marks.append(item)
		if item.wanted and item.loud and item.kind != MARK:
			said[item.talk] = true
	for key: Array in _items.keys():
		var item: Item = _items[key]
		if item.wanted:
			item.strength = minf(item.strength + delta / FADE_IN, 1.0)
			_fading = _fading or item.strength < 1.0
			continue
		item.strength = maxf(item.strength - delta / FADE_OUT, 0.0)
		if not item.pinned:
			item.box.position = _tip(xf, item.world) + item.offset
		var covers := marks.any(func(m: Item) -> bool: return (item.kind == MARK or m.talk != item.talk) and m.box.intersects(item.box))
		# With two speaking there is room for no fading words at all, not even their own line before.
		covers = covers or (item.loud and item.kind != MARK and not said.is_empty() and (said.size() > 1 or not said.has(item.talk)))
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
			return i.stood and i.kind != MARK and i.talk != under.get_instance_id() and i.box.has_point(point)):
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
		now.append([item.kind, item.mark, item.mood, item.box, item.rows, item.alpha(), item.stem])
	if now != _seen:
		_seen = now
		redraws += 1
		queue_redraw()


## The font the words are drawn with: the game's own small one, with a glyph cache no one else writes into. In the shared
## cache their letters are spread over many textures, and every change of texture is a draw call.
static func words_font() -> FontVariation:
	if not _fonts.has(UiTheme.lettering):
		var font: FontVariation = UiTheme.font_for(UiTheme.TEXT_S).duplicate()
		if font.base_font is FontFile:
			font.base_font = font.base_font.duplicate()
		_fonts[UiTheme.lettering] = font
	return _fonts[UiTheme.lettering]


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
				draw_string(words_font(), item.box.position + Vector2(_PAD.x * 0.5, _BASELINE + UiTheme.LINE_S * i), item.rows[i],
					HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.px(UiTheme.TEXT_S), Color(INK, item.alpha()))


## A bubble's box as the marks' are drawn, as [rect, whether it is the dark edge]: flat, a one-unit edge, cut corners,
## and with `tail` the marks' small stepped tail, its tip in the column `tip`, and under that a stem `stem` long, as
## wide as the tip. No two pieces overlap, so a faded one is faded evenly.
static func box_pieces(box: Rect2, tip: float, tail: bool, stem := 0.0) -> Array:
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
	if stem <= 0.0:
		out.append([Rect2(tip - 1, bottom + 3, 3, 1), true])
		return out
	out.append_array([[Rect2(tip - 1, bottom + 3, 1, stem + 1), true], [Rect2(tip, bottom + 3, 1, stem + 1), false],
		[Rect2(tip + 1, bottom + 3, 1, stem + 1), true]])
	return out


## A present line's box has the tail (out loud the line before too), its column under the speaker as near as the box reaches.
func _draw_box(atlas: Texture2D, item: Item) -> void:
	var ink := Color(INK, item.alpha())
	var fill := Color(FILL[item.mood], item.alpha())
	var tip := TalkPlace.column(item.box, item.box.position.x - item.offset.x)
	for piece: Array in box_pieces(item.box, tip, item.tail, item.stem):
		draw_texture_rect_region(atlas, piece[0], TalkMarks.WHITE, ink if piece[1] else fill)
