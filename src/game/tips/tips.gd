class_name Tips
extends Node
const BPX118 := preload("res://src/core/bench_prof.gd")
## The tutorial's runner (spec 5.4, 5.5): which tip cards have been seen (per god, or once ever), the queue for the screen that is up, and the
## rules for when a card may show. TipBook says what a card is; the overlay draws it; the host (a screen or the mission) answers the questions
## in the host contract below. With no instance every static returns at once, so a scripted run never shows, marks or saves a tip (TUT-1).
##
## Host contract (duck-typed, each optional method is checked with has_method):
##   tip_rect(target) -> Rect2 in tip_canvas()'s coordinates (Rect2() = not on screen now)   tip_canvas() -> CanvasItem
##   tip_done(cond) -> bool          tips_blocked() -> bool          tip_clock() -> float (INF off a clock)
##   tip_sequence() -> Array[StringName] (non-empty on the guided night only)       tip_god_type() -> String
##   tip_freeze(on, paused)          tip_shown(id)                    tips_off()
## Overlay (TipOverlay): show_card(card, target, last), update_target(target), hide_card(); its next_pressed and skip_confirmed signals call
## next() and turn_off(). A host rect is mapped from tip_canvas() to the overlay's coordinates (TipOverlay.map_rect) before it goes there.

## The most event cards one mission night shows, and the least time between two of them (waived while a tip_sequence() runs).
const EVENT_CAP := 3
const EVENT_GAP := 20.0
## An event card that waited this long (seconds, counted while no card is up) is dropped for this visit, unmarked.
const STALE := 20.0
## No card while the mission's clock shows less than this (seconds left).
const CLOCK_GUARD := 15.0
## Scripted runs that never get tips (prefix match: `--capture-descend-real=x` and every `=` form too). The others are classified by Game.file_branch() and DescendPreview.wanted().
const NO_TIPS_ARGS := ["--capture", "--bench", "--mission"]

## Game's: pause open, fader not clear, page fade busy, descend transition busy. A null Callable blocks nothing.
static var global_block := Callable()
## Game's: is the game paused (what an explain card's close hands back to the host as `paused`).
static var game_paused := Callable()
static var _live: Tips = null

var _settings: Settings
var _settings_path := ""
var _overlay: TipOverlay
var _slot: GodSlot
var _write := Callable()
var _host: Object
var _screen := &""
var _queue: Array[StringName] = []  ## this visit's cards, by order
var _waited := {}  ## id -> seconds waited while no card was up
var _dropped := {}  ## ids dropped or skipped for this visit
var _replayed := {}  ## ids queued by replay(): they may drop like events
var _session_seen := {}  ## non-global ids seen with no god open
var _current := &""
var _current_follow := false  ## the card up is a follow-up in a chain
var _current_card := {}
var _history: Array[StringName] = []
var _now := 0.0
var _night_events := 0  ## mission event cards shown this visit
var _night_last := -INF
var _last_closed := &""  ## the card Next / its condition closed last: the one a follow-up card's `after` names
var _seq: Array = []  ## the host's tip_sequence(), read once a step
var _hidden := false  ## the card up is hidden while a block holds (it is neither closed nor marked)
var _visit_shown := {}  ## ids shown on this host visit: what Replay tips brings back


## Whether a run gets tips: a window (not headless), on the player's files or the tips test's own, never a scripted run.
static func allowed(args: PackedStringArray, headless: bool) -> bool:
	if headless or not (Game.file_branch(args) in ["", "tips"]) or DescendPreview.wanted(args):
		return false
	for arg in args:
		for flag: String in NO_TIPS_ARGS:
			if arg.begins_with(flag):
				return false
	return true


static func live() -> Tips:
	return _live if is_instance_valid(_live) else null


static func on() -> bool:
	var t := live()
	return t != null and t._settings != null and t._settings.tips


## Forget the live runner and Game's hooks (the test suites call it between suites).
static func reset() -> void:
	_live = null
	global_block = Callable()
	game_paused = Callable()


func setup(s: Settings, settings_path: String, overlay: TipOverlay = null) -> Tips:
	_settings = s
	_settings_path = settings_path
	_overlay = overlay
	if overlay != null:
		if not overlay.next_pressed.is_connected(Tips.next):
			overlay.next_pressed.connect(Tips.next)
		if not overlay.skip_confirmed.is_connected(Tips.turn_off):
			overlay.skip_confirmed.connect(Tips.turn_off)
	process_mode = Node.PROCESS_MODE_ALWAYS
	return self


func _enter_tree() -> void:
	_live = self


func _exit_tree() -> void:
	if _live == self:
		_live = null


## The god whose `tips_seen` marks go (null = no god open); `write` saves it.
static func set_god(slot: GodSlot, write: Callable) -> void:
	var t := live()
	if t != null:
		t._slot = slot
		t._write = write


## A screen is up and has the host contract; its enter cards queue now.
static func screen_ready(host: Node, key: StringName) -> void:
	var t := live()
	if t != null:
		t._open(host, key)


static func screen_gone(host: Node) -> void:
	var t := live()
	if t != null and host == t._host:
		t._close_host()


## A named first-time event; only the cards of the screen that is up are raised.
static func event(name: StringName) -> void:
	var t := live()
	if t != null:
		t._raise(name)


static func seen(id: StringName) -> bool:
	var t := live()
	return t != null and t._is_seen(id)


static func current() -> StringName:
	var t := live()
	return t._current if t != null else &""


## The cards shown this session, in order.
static func history() -> Array[StringName]:
	var t := live()
	var none: Array[StringName] = []
	return t._history.duplicate() if t != null else none


## The card's Next / Got it: an explain card is marked seen and closes.
static func next() -> void:
	var t := live()
	if t != null and t._current != &"" and t._current_card.get("kind", &"") == &"explain":
		t._finish()


## The player turned tips off: saved, the card closes unmarked, the host is told.
static func turn_off() -> void:
	var t := live()
	if t != null:
		t._turn_off()


## Options' "Show tips again": every card unseen, ever and for this god.
static func show_again(slot: GodSlot) -> void:
	var t := live()
	if t != null:
		t._show_again(slot)


## The current screen's cards queue again for this visit, seen or not (Mission Info's "Replay tips").
static func replay(screen: StringName) -> void:
	var t := live()
	if t != null:
		t._replay(screen)


func _process(delta: float) -> void:
	var t__ := BPX118.begin()
	_process__raw(delta)
	BPX118.add(&"p:tips", t__)


func _process__raw(delta: float) -> void:
	advance(delta)


## One step of the runner (what _process does; a suite calls it with its own delta).
func advance(delta: float) -> void:
	_now += delta
	if _screen != &"" and not is_instance_valid(_host):  # freed with a card up: it closes, nothing marked
		_close_host()
	if _current != &"":
		_step_current()
		return
	if not is_instance_valid(_host):
		return
	_seq = _sequence()
	if _queue.is_empty() and _seq.is_empty():
		return
	for id in _queue:
		_waited[id] = float(_waited.get(id, 0.0)) + delta
	_drop_stale()
	if _settings == null or not _settings.tips or _blocked():
		return
	var id := _next_candidate()
	if id != &"":
		_show(id)


func _open(host: Node, key: StringName) -> void:
	if _screen != &"" and host == _host and key == _screen:
		return  # the same screen again: nothing changes (the night's cap, gap and chain stay)
	if _screen != &"":
		_close_host()
	_connect_host(host)
	_screen = key
	_visit_shown.clear()
	_queue.clear()
	_waited.clear()
	_dropped.clear()
	_replayed.clear()
	_night_events = 0
	_night_last = -INF
	_last_closed = &""
	for c: Dictionary in TipBook.for_screen(key):
		if c.trigger == &"enter" and not _is_seen(c.id) and c.id != _current:
			_queue.append(c.id)


func _connect_host(host: Node) -> void:
	_host = host
	var exiting := _on_host_exiting.bind(host)
	if not host.tree_exiting.is_connected(exiting):
		host.tree_exiting.connect(exiting)


func _on_host_exiting(host: Node) -> void:
	if host == _host:
		_close_host()


## The host is gone or left: its card closes unmarked (no call on a freed host), its queue is dropped.
func _close_host() -> void:
	if _current != &"":
		_hide(is_instance_valid(_host))
	_host = null
	_seq = []
	_screen = &""
	_queue.clear()
	_waited.clear()
	_dropped.clear()
	_replayed.clear()
	_visit_shown.clear()


func _raise(name: StringName) -> void:
	if not is_instance_valid(_host) or _settings == null or not _settings.tips:
		return
	_seq = _sequence()
	var waived := _seq.size() > 0
	for c: Dictionary in TipBook.for_event(name):
		var id: StringName = c.id
		if c.screen != _screen or _is_seen(id) or _queue.has(id) or _dropped.has(id) or id == _current or _seq.has(id):
			continue
		if not waived and _capped(c):
			continue
		_insert(id)


## A mission event card (not an enter card, not the guided night's own): the cap and the gap apply to it.
func _counts(c: Dictionary) -> bool:
	return c.screen == &"mission" and c.trigger != &"enter" and c.trigger != &"guided"


## A mission event card the cap or the gap holds back is not queued (nothing marked).
func _capped(c: Dictionary) -> bool:
	return _counts(c) and (_night_events >= EVENT_CAP or _now - _night_last < EVENT_GAP)


func _insert(id: StringName) -> void:
	var order := int(TipBook.card(id).order)
	var at := _queue.size()
	for i in _queue.size():
		if int(TipBook.card(_queue[i]).order) > order:
			at = i
			break
	_queue.insert(at, id)
	_waited[id] = 0.0


func _replay(screen: StringName) -> void:
	if not is_instance_valid(_host) or screen != _screen:
		return
	for c: Dictionary in TipBook.for_screen(screen):
		var id: StringName = c.id
		if c.trigger == &"guided" or id == _current or _queue.has(id) or not _visit_shown.has(id):
			continue  # only the cards that showed on this visit come back
		_dropped.erase(id)
		_replayed[id] = true
		_insert(id)


## Event and replayed cards drop; an enter card waits as long as its screen is up; a sequence card never drops.
func _droppable(id: StringName) -> bool:
	if _seq.has(id) or _in_chain(id):
		return false
	return _replayed.has(id) or TipBook.card(id).trigger != &"enter"


## A follow-up: its `after` is the card just closed, on this screen. It shows as soon as that one closes, ignores EVENT_GAP, is not an event
## card of its own (not counted toward EVENT_CAP).
func _follows(c: Dictionary) -> bool:
	return c.after != &"" and c.after == _last_closed and c.screen == _screen


## True while the card's chain is still running: the card it follows is up, queued or just closed.
func _in_chain(id: StringName) -> bool:
	var after: StringName = TipBook.card(id).after
	return after != &"" and (after == _current or after == _last_closed or _queue.has(after))


func _has_follower(id: StringName) -> bool:
	for q in _queue:
		if TipBook.card(q).after == id:
			return true
	return false


func _drop_stale() -> void:
	var i := 0
	while i < _queue.size():
		var id := _queue[i]
		if _droppable(id) and float(_waited.get(id, 0.0)) > STALE:
			_queue.remove_at(i)
			_waited.erase(id)
			_replayed.erase(id)
			_dropped[id] = true
		else:
			i += 1


## Pause, a fade, the host's own moment (a banner, the loss warning) or a clock under the guard.
func _blocked() -> bool:
	if global_block.is_valid() and bool(global_block.call()):
		return true
	if _host.has_method("tips_blocked") and bool(_host.call("tips_blocked")):
		return true
	return _host.has_method("tip_clock") and float(_host.call("tip_clock")) < CLOCK_GUARD


func _sequence() -> Array:
	if is_instance_valid(_host) and _host.has_method("tip_sequence"):
		return _host.call("tip_sequence")
	return []


func _god_type() -> String:
	return String(_host.call("tip_god_type")) if is_instance_valid(_host) and _host.has_method("tip_god_type") else ""


## The target's rect in the host's canvas, or Rect2() when there is none or it is not on screen.
func _rect(card: Dictionary) -> Rect2:
	var target: StringName = card.get("target", &"")
	if target == &"" or not _host.has_method("tip_rect"):
		return Rect2()
	var r: Rect2 = _host.call("tip_rect", target)
	if not r.has_area():
		return Rect2()
	if _overlay != null and _host.has_method("tip_canvas"):
		var from: Variant = _host.call("tip_canvas")  # the host's canvas -> the overlay's (TUT-12)
		if from is CanvasItem and is_instance_valid(from):
			return _overlay.map_rect(r, from)
	return r


## The next card that may show: the sequence's first unseen card (it shows centred when its target has no area), else the queue's first card whose
## `after` is seen and whose target has area.
func _next_candidate() -> StringName:
	for id: StringName in _seq:
		if not _is_seen(id):
			return id
	for id in _queue:
		var c := TipBook.card(id)
		var after: StringName = c.after
		if after != &"" and not _is_seen(after):
			continue
		if c.target != &"" and not _rect(TipBook.resolved(id, _god_type())).has_area():
			return &""  # in order: this card waits for its target, and the ones behind it wait with it
		return id
	return &""


func _show(id: StringName) -> void:
	var c := TipBook.resolved(id, _god_type())
	var follow := _follows(c)
	if _counts(c) and _seq.is_empty() and not _replayed.has(id) and not follow:
		if _night_events >= EVENT_CAP:
			_queue.erase(id)  # another card took the night's last place
			_waited.erase(id)
			_dropped[id] = true
			return
		if _now - _night_last < EVENT_GAP:
			return  # waits for the gap (STALE drops it if the gap outlasts it)
	_queue.erase(id)
	_waited.erase(id)
	_current = id
	_current_follow = follow
	_current_card = c
	if _counts(c) and not follow:
		_night_events += 1  # a chain counts once (its head); its gap clock starts when its last card closes (_finish)
		if not _has_follower(id):
			_night_last = _now
	_history.append(id)
	_visit_shown[id] = true
	if c.kind == &"explain" and _host.has_method("tip_freeze"):
		_host.call("tip_freeze", true, false)
	if _overlay != null:
		_overlay.show_card(c, _rect(c), _is_last())
	if _host.has_method("tip_shown"):
		_host.call("tip_shown", id)


func _is_last() -> bool:
	if not _queue.is_empty():
		return false
	for id: StringName in _seq:
		if id != _current and not _is_seen(id):
			return false
	return true


func _step_current() -> void:
	if _settings == null or not _settings.tips:
		_hide(true)
		return
	var blocked := _blocked()
	if blocked != _hidden:
		_set_hidden(blocked)
	if not blocked:
		var rect := _rect(_current_card)
		if _overlay != null:
			_overlay.update_target(rect)
	if _current_card.kind == &"action" and _host.has_method("tip_done") and bool(_host.call("tip_done", _current_card.until)):
		_finish()


## A block holds (the loss warning, Mission Info, the legend, a banner, the last seconds, pause): the card hides, input passes and an explain
## card lets the night go; the block lifts: the card is back and an explain card freezes the night again. Nothing is closed or marked.
func _set_hidden(on: bool) -> void:
	_hidden = on
	if _overlay != null:
		_overlay.suspend(on)
	if _current_card.get("kind", &"") == &"explain" and is_instance_valid(_host) and _host.has_method("tip_freeze"):
		if on:
			_host.call("tip_freeze", false, game_paused.is_valid() and bool(game_paused.call()))
		else:
			_host.call("tip_freeze", true, false)


## Mark the card seen and close it.
func _finish() -> void:
	var id := _current
	if _current_follow and _counts(_current_card) and not _has_follower(id):
		_night_last = _now  # the chain's last card closes: the gap starts
	_hide(true)
	_mark(id)
	_last_closed = id


## Close the card without marking it. `host_alive`: the host may be called (its freeze is undone).
func _hide(host_alive: bool) -> void:
	var was_explain: bool = _current_card.get("kind", &"") == &"explain"
	_hidden = false
	_current = &""
	_current_card = {}
	if _overlay != null:
		_overlay.hide_card()
	if was_explain and host_alive and is_instance_valid(_host) and _host.has_method("tip_freeze"):
		_host.call("tip_freeze", false, game_paused.is_valid() and bool(game_paused.call()))


func _turn_off() -> void:
	if _settings == null:
		return
	_settings.tips = false
	_settings.save_to(_settings_path)
	if _current != &"":
		_hide(is_instance_valid(_host))
	_queue.clear()
	_waited.clear()
	if is_instance_valid(_host) and _host.has_method("tips_off"):
		_host.call("tips_off")


func _show_again(slot: GodSlot) -> void:
	if _settings == null:
		return
	_settings.tips_seen = PackedStringArray()
	_settings.save_to(_settings_path)
	_session_seen.clear()
	if slot != null:
		slot.tips_seen = PackedStringArray()
		if _write.is_valid():
			_write.call()


func _is_seen(id: StringName) -> bool:
	if _session_seen.has(id):
		return true
	var key := String(id)
	if TipBook.is_global(id):
		return _settings != null and _settings.tips_seen.has(key)
	return _slot != null and _slot.tips_seen.has(key)


## Seen ids go to the god (written at once), the account-wide ones to the settings (saved at once); no god open: this session only.
func _mark(id: StringName) -> void:
	if _settings == null or not _settings.tips or _is_seen(id):
		return
	var key := String(id)
	if TipBook.is_global(id):
		_settings.tips_seen.append(key)
		_settings.save_to(_settings_path)
	elif _slot != null:
		_slot.tips_seen.append(key)
		if _write.is_valid():
			_write.call()
	else:
		_session_seen[id] = true
