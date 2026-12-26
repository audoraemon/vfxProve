class_name WorldMap
extends Node
const BPX153 := preload("res://src/core/bench_prof.gd")
## The World Map (World Map + Conquer Progress, Task 5): the page between the Chamber's table and Prepare. Six spots (WorldLayout): the two towns
## the god can go to, and four sealed ones. A town shows its people's percent; a town not yet opened says what opens it. Arrows or the mouse
## choose, Enter or the Descend button goes down, Esc or Back returns. Whether the god can descend is HubStatus's word.

## "descend" (the chosen town is `selected`) or "back".
signal action(name: String)

const SEALED_LINE := "Beyond your reach"
const LOCK_LINE := "Conquer %d%% of %s"
const NO_NIGHT := "No night waits there yet"
const HINT := "Arrows: choose   Enter: Descend   Esc: Back"
## The hint while the card fan is open: Esc folds the fan, not leaves the map.
const FAN_HINT := "Arrows: choose   Space: flip   Enter: Descend   Esc: Fold"
## The key hint is shown on a god slot's first few maps of a session only.
const HINT_VISITS := 3
const TITLE := "THE KNOWN WORLD"
## The parchment card on the map's calm vellum, the brass Back tab on the frame, and where the hint and a refusal's line are written.
const PLATE := Rect2(229.0, 268.0, 214.0, 64.0)
## Crusade War 2 (spec 6.6): a town the crusade has marched on needs more rows (the tool it brings, Halcyon's level, veterans, banners, what a fall costs),
## so its plate grows upward by one row (PLATE_ROW) for each beyond the usual two, down to PLATE_TOP_MIN (Aldermere's spot ends at 238: the card keeps
## clear of it, so its top margin shrinks a little at the most rows). PLATE_TALL is the most it grows, what no symbol may touch.
const PLATE_ROW := 11.0
const PLATE_TOP_MIN := 239.0
const PLATE_TALL := Rect2(229.0, 239.0, 214.0, 93.0)
## A tool's glyph (a square cell, design px) under the crossed swords, and the gap between two.
const GLYPH := 18.0
const GLYPH_GAP := 2.0
const BACK := Rect2(18.0, 339.0, 46.0, 15.0)
const HINT_Y := 357.0
## The fan's tarot cards (frame units): a front is at most FRONT_MAX_W wide (tarot proportions, TarotCard.TAROT), FAN_GAP apart, centred on
## FAN_CY; the back it turns to is BACK_SIZE (TarotCard.back_layout fits every card's text in it); CARD_MARGIN keeps both off the page's edge.
const FRONT_MAX_W := 150.0
const FAN_GAP := 8.0
const FAN_CY := 176.0
const BACK_SIZE := Vector2(156.0, 300.0)
const CARD_MARGIN := 12.0
## A flip's seconds, and with the Short transitions option.
const FLIP_SECONDS := 0.35
const FLIP_SHORT := 0.1
## The deal (Tarot Mission Cards §4): each card flies up face down DEAL_FLY after the one before's DEAL_STAGGER, then turns face up in DEAL_TURN.
const DEAL_STAGGER := 0.12
const DEAL_FLY := 0.30
const DEAL_TURN := 0.25
## The pick: the card rises to the page's centre and the rest fall away in CHOOSE_SECONDS; a turned card turns back this fast meanwhile.
const CHOOSE_SECONDS := 0.5
const CHOOSE_TURN := 0.12
## Hover: the focused card eases lit in HOVER_IN; its corner curls (and a glint crosses) every CURL_EVERY from 0.15 s on; a shine follows the pointer.
const HOVER_IN := 0.12
const CURL_EVERY := 2.4
const CURL_SECONDS := 0.6
const GLINT_SECONDS := 0.5
## The Lantern Hunt's card: its ember ground and gold.
const HUNT_GROUND := Color(0.20, 0.07, 0.06)
const HUNT_GOLD := Color("d8b23a")
const LINE_Y := 262.0
## The match cut with the Chamber's World Table (GodChamber.end_frame("descend")): the table's little map as the room shows it at rest
## (room units), and how long the map page takes to rise out of it and to sink back into it.
const TABLE_MAP := Rect2(215.0, 232.0, 200.0, 28.0)
## A name ribbon's height, the width of each folded end, and how much of the art's width one end takes.
const RIBBON_H := 17.0
const RIBBON_END := 12.0
const RIBBON_CUT := 0.115
## Crusade War (CW33): the crossed-swords symbol beside a town the crusade has marched on. A loop of SWORDS_LOOP seconds while it is at the
## gates (the swords splay apart, strike, spark and settle), still while it is only warned. Drawn in the 640 x 360 design frame, so it is
## crisp at every window size; SWORDS_BOX is its square, set to the right of the town's name ribbon.
const SWORDS_LOOP := 1.2
const SWORDS_BOX := 40.0
## The half-angle between the two blades (radians from straight up; negative: splayed outward) at rest, at the wind-up, at the blow and
## at the still pose of a warned town.
const SWORD_REST := -0.10
const SWORD_WIND := -0.20
const SWORD_BLOW := 0.74
const SWORD_CROSS := 0.62
const SWORD_STILL := 0.52
## The medallion's rim, and at the blow.
const SWORDS_RIM := 2.0
const SWORDS_RIM_HIT := 3.0
## The two blades' sides (left, right), and the still pose of a warned town.
const SWORD_SIDES: Array[float] = [-1.0, 1.0]
const STILL_POSE := {"angle": SWORD_STILL, "spark": 0.0}
const BANNER_EDGE := Color(0.10, 0.02, 0.02)
const BANNER_CLOTH := Color(0.66, 0.09, 0.07)
const BANNER_HEM := Color(0.88, 0.30, 0.22)
const BANNER_WORDS := Color(1.0, 0.93, 0.80)
const BESIEGED := "BESIEGED"
const BESIEGED_LINE := "Besieged: pays no Faith"
## The lettering face and its sizes: names and title, and the card's heading.
const NAME_FONT := "res://assets/fonts/Jersey10-Regular.ttf"
const NAME_SIZE := 13
const HEAD_SIZE := 16
## Every picture the map draws (names under assets/chamber/), for the warm-up.
const PIECES := ["map", "map/land", "map/note", "map/seal", "map/seal_off", "map/tag", "map/pointer", "map/plate", "map/ribbon", "map/ship_0", "map/ship_1",
	"map/cloud_0", "map/cloud_1", "map/cloud_2", "map/cloud_3", "map/cloud_4", "map/cloud_5"]
const RISE_SECONDS := 0.7
const SINK_SECONDS := 0.45
## How long a newly opened town's fog takes to burn away.
const REVEAL_SECONDS := 2.6
## Ink on parchment, the parchment card, the wax of the Descend seal, the wood outside the painting.
const INK := Color(0.20, 0.11, 0.05)
const CARD := Color(0.86, 0.70, 0.44)
const WAX := Color(0.56, 0.11, 0.08)
const WOOD := Color(0.145, 0.07, 0.094)
const GOD_COL := {
	"ruin": Color("e8602a"), "passage": Color("4a90e8"), "veil": Color("3ab8a8"),
	"decree": Color("f0d890"), "death": Color("98d880"), "dominion": Color("a060e0"),
}

## Off in FLOW, --capture and headless runs: the map is drawn at rest (no drift, no flicker, no reveal).
static var moving := true
## The towns each god slot's map has already shown open, this session: a town that opens later burns its fog away once.
static var _known := {}
## Where the sea glints, found once for the session.
static var _sparks := PackedVector2Array()
static var _prewarmed := false
static var _blob: Texture2D
static var _flat: Texture2D
static var _hole: Texture2D
static var _bold: Font
static var _visits := {}
var _banners := {}

var selected := ""
## The spot under the mouse ("" for none), and the button under it ("descend", "back" or "").
var hovered := ""
var hovered_button := ""
## A one-off message shown above the info plate ("" for none).
var line := ""
var status: HubStatus
var _slot: GodSlot
var _ui: Control
var _fx: Control
var _faith: ColorRect
var _glow: Control
var _top: Control
var _dev := false
var _t := 0.0
## --fan-demo (dev only): a scripted fan timeline for videos; _demo_t runs from the fan's opening, _demo_step counts the beats fired.
var _demo := false
var _demo_t := -1.0
var _demo_step := 0
const DEMO_BEATS := [1.6, 3.0, 5.0, 5.6, 6.2, 8.5]
## Seconds left of the scene that plays when a town has just opened (input waits), and of the Descend seal's press.
var _scene := 0.0
var _press := 0.0
## The card fan (Mission Cards §3): the night's cards in the chosen town while Descend's fan is open, the one the keys or the mouse
## rest on, and the card picked (null until a pick; Game reads its id and tier).
var cards: Array[MissionCard] = []
var fan_open := false
var focus := 0
## Each card's mission name, built once per fan open (the fan is redrawn many times a second).
var _fan_names: PackedStringArray = []
var _fan_size := NAME_SIZE  # the fan's name lettering: one size for all its cards, so the longest name stands on one banner line
## Each card's words (`card_text`), built once per fan open with the names.
var _fan_text: Array[Dictionary] = []
var picked: MissionCard = null
## The card turned over (-1 none), and one view per card while the fan is open (children of _ui, above the map).
var flipped := -1
var views: Array[TarotCardView] = []
## Whether the Short transitions option is on (set by setup), and whether a card was turned over on this map yet.
var short := false
## The pick's rise is running (input is ignored but a key or click, which skips it), and the deal / rise clocks (-1 not running).
var choosing := false
var _deal_t := -1.0
## How many cards have landed in the running deal (each lands with a card_deal swish).
var _deal_landed := 0
var _choose_t := -1.0
var _descended := false
var _flipped_once := false
## "slot:mission" -> the seal on that mission's card was cracked by a flip this session (not saved).
static var _cracked := {}
var _drawn_memo := {}
var _night_memo := {}
var _descend_memo := -1
## The match cut: the Chamber's end frame, seconds into the rise (-1: none) and into the sink, what to call when the sink ends, and
## the two full-area sheets that carry the table's colour behind and over the page while it moves.
var _frame := {}
var _rise := -1.0
var _sink := -1.0
var _sink_then := Callable()
var _under: ColorRect
var _over: ColorRect
var _page_sound := true
## Town id -> seconds since its fog began to burn away.
var _reveal := {}


func setup(slot: GodSlot, p_dev := false, p_short := false) -> WorldMap:
	_slot = slot
	short = p_short
	_dev = p_dev
	status = HubStatus.new(slot)
	# The town last played, when it is open and a night is drawn there (a Hunt due, or a tier it hosts nothing of, would only buzz).
	selected = Conquest.HOME
	if WorldLayout.is_town(slot.last_town) and Conquest.is_open(slot, slot.last_town) and GodNight.draw(slot, slot.last_town) != "":
		selected = slot.last_town
	var args := OS.get_cmdline_user_args()
	_demo = "--fan-demo" in args
	if "--flow-test" in args or "--capture" in args or DisplayServer.get_name() == "headless":
		moving = false
	_note_opened()
	_visits[slot.index] = int(_visits.get(slot.index, 0)) + 1
	if not _reveal.is_empty():
		UiSound.play(&"chamber_chime")
		_scene = REVEAL_SECONDS + 0.4  # the opening is watched: the map waits for it
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_ui = UiScale.design_frame(layer, Control.MOUSE_FILTER_STOP)
	_ui.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_ui.draw.connect(_draw_ui)
	# As the Chamber: the blocker takes the mouse and hands it on in frame units; the 640x360 child ignores it.
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_ui.get_parent() as Control).gui_input.connect(_on_blocker_input)
	# Over the painting: the god's faith on the land, the weather of the map (clipped to the vellum), the lights (added), the writing.
	_faith = ColorRect.new()
	_faith.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faith.size = Vector2(640.0, 360.0)
	_faith.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/game/ui/world_faith.gdshader")
	_faith.material = mat
	_ui.add_child(_faith)
	_set_faith()
	_fx = _layer(_draw_fx)
	_fx.position = WorldLayout.LAND.position
	_fx.size = WorldLayout.LAND.size
	_fx.clip_contents = true
	_glow = _layer(_draw_glow)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add
	_top = _layer(_draw_top)
	_top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(moving)
	Tips.screen_ready(self, &"world")
	return self


func _exit_tree() -> void:
	_free_views()
	Tips.screen_gone(self)


## The tutorial's host contract (Tips): the rect of a card's target in tip_canvas(), Rect2() when it is not on screen. The cards are drawn
## only while the fan is open (TUT-11).
func tip_rect(target: StringName) -> Rect2:
	if not fan_open or cards.is_empty():
		return Rect2()
	match target:
		&"first_card":
			return _shown_rect(0)
		&"card_pay":
			return card_pay_rect(flipped, cards.size()) if flipped >= 0 else Rect2()
		&"tier_mark":
			for i in cards.size():
				if cards[i].tier >= 2:
					return TarotCard.front_layout(_shown_rect(i), _fan_names[i] if i < _fan_names.size() else "").medallion
	return Rect2()


func tip_canvas() -> CanvasItem:
	return _ui


## No card while a town's opening scene plays, the page rises or sinks, the cards are dealt, or a card is picked.
func tips_blocked() -> bool:
	return busy() or _deal_t >= 0.0 or choosing


## Where card `i` is drawn now (the focused card lifts and grows while the map moves), its resting rect when it has no view.
func _shown_rect(i: int) -> Rect2:
	if i >= 0 and i < views.size():
		return views[i].drawn_rect()
	return card_rect(i, cards.size())


func _layer(draw_fn: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = Vector2(640.0, 360.0)
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(draw_fn)
	_ui.add_child(c)
	return c


## Which towns this slot's map has shown open: the first map of a session takes today's as known; a town opened since burns its fog away.
func _note_opened() -> void:
	var now := PackedStringArray()
	for id in WorldLayout.ids():
		if WorldLayout.is_town(id) and Conquest.is_open(_slot, id):
			now.append(id)
	if _known.has(_slot.index) and moving:
		for id in now:
			if not (_known[_slot.index] as PackedStringArray).has(id):
				_reveal[id] = 0.0
	_known[_slot.index] = now


## True while a newly opened town's scene plays, or the page is rising from or sinking into the table: clicks and keys wait.
func busy() -> bool:
	return _scene > 0.0 or _rise >= 0.0 or _sink >= 0.0


## The Chamber's zoom into the World Table ended on `frame` (GodChamber.end_frame): the page rises out of the table's little map, in
## the table's colour at first, in place of the generic fade. False when the map is at rest (a test, a capture): the fade is used.
func chamber_arrival(frame: Dictionary) -> bool:
	_page_sound = false  # the Chamber unrolls the map itself on this way in
	if not moving or _ui == null:
		return false
	_frame = frame
	_sheets()
	_rise = 0.0
	_sink = -1.0
	_pose(0.0)
	return true


## Back to the Chamber: the page sinks into the table's little map, then calls `then` once. False when the map is at rest.
func chamber_departure(frame: Dictionary, then: Callable) -> bool:
	if not moving or _ui == null:
		return false
	if _sink >= 0.0:
		return true
	_frame = frame
	_sheets()
	_sink_then = then
	_sink = 0.0
	_rise = -1.0
	return true


## The table's map on the frame at the end of the Chamber's zoom: the room scaled by `zoom` about `focus`, the focus on `centre`.
func table_rect() -> Rect2:
	var zoom: float = _frame.get("zoom", 2.2)
	var focus: Vector2 = _frame.get("focus", Vector2(316.0, 262.0))
	var centre: Vector2 = _frame.get("centre", Vector2(320.0, 180.0))
	return Rect2(centre + (TABLE_MAP.position - focus) * zoom, TABLE_MAP.size * zoom)


func _sheets() -> void:
	if _under != null:
		return
	var layer := _ui.get_parent().get_parent()
	_under = ColorRect.new()
	_over = ColorRect.new()
	for sheet: ColorRect in [_under, _over]:
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.add_child(sheet)
	layer.move_child(_under, 0)


## Places the page `u` of the way (0: lying in the table's map, 1: filling the frame) and colours the sheets.
func _pose(u: float) -> void:
	var f := UiScale.frame_scale()
	var base := UiScale.design_offset()
	var from := table_rect()
	var e := u * u * (3.0 - 2.0 * u)
	var rect := Rect2(from.position.lerp(Vector2.ZERO, e), from.size.lerp(Vector2(640.0, 360.0), e))
	_ui.scale = Vector2(f * rect.size.x / 640.0, f * rect.size.y / 360.0)
	_ui.position = base + rect.position * f
	var col: Color = _frame.get("color", Color(0.1, 0.2, 0.42))
	# The writing is laid on once the page has nearly risen: text redrawn at a new scale every frame is what made the move stutter.
	if _top != null:
		_top.visible = u > 0.82
		_top.modulate.a = clampf((u - 0.82) / 0.18, 0.0, 1.0)
	if _under != null:
		_under.color = col.lerp(WOOD, e)
		_over.color = Color(col.r, col.g, col.b, pow(1.0 - u, 1.6))
		_under.visible = u < 1.0
		_over.visible = u < 1.0


func _process(delta: float) -> void:
	var t__ := BPX153.begin()
	_process__raw(delta)
	BPX153.add(&"p:world_map", t__)


func _process__raw(delta: float) -> void:
	_t += delta
	if _demo:
		_run_demo(delta)
	if _page_sound:
		_page_sound = false
		UiSound.play(&"chamber_page")  # the map is unrolled (not on the way in from the table: the Chamber's own unroll is heard)
	if _rise >= 0.0:
		_rise += delta
		if _rise >= RISE_SECONDS:
			_rise = -1.0
			_pose(1.0)
		else:
			_pose(_rise / RISE_SECONDS)
	elif _sink >= 0.0:
		_sink += delta
		_pose(1.0 - minf(1.0, _sink / SINK_SECONDS))
		if _sink >= SINK_SECONDS:
			_sink = -1.0
			var then := _sink_then
			_sink_then = Callable()
			if then.is_valid():
				then.call()
			return
	_scene = maxf(0.0, _scene - delta)
	_press = maxf(0.0, _press - delta)
	for id: String in _reveal.keys():
		_reveal[id] += delta
		if _reveal[id] >= REVEAL_SECONDS:
			_reveal.erase(id)
	if _faith != null:
		(_faith.material as ShaderMaterial).set_shader_parameter("time", _t)
	_advance_views(delta)
	_redraw()


## The night drawn in a town, asked once for the life of this map (the god does not change while the map is up, and the map is drawn
## many times a second).
func drawn_in(id: String) -> String:
	if not _drawn_memo.has(id):
		_drawn_memo[id] = GodNight.draw(_slot, id)
	return _drawn_memo[id]


func _can_descend() -> bool:
	if _descend_memo < 0:
		_descend_memo = 1 if status.can_descend() else 0
	return _descend_memo == 1


## "sealed", "locked", "dim" (open, but no night is drawn there; a conquered town too), "besieged" (the crusade is at its gates and its night is
## drawn), "conquered" or "open".
func spot_state(id: String) -> String:
	if not WorldLayout.is_town(id):
		return "sealed"
	if not Conquest.is_open(_slot, id):
		return "locked"
	if drawn_in(id) == "":
		return "dim"  # before "conquered" (spec 4.6): a conquered town with no night to go to is dim too
	if Conquest.besieged(_slot, id):
		return "besieged"  # before "conquered": a besieged 100% town is not conquered while it waits (CW4)
	if Conquest.conquered(_slot, id):
		return "conquered"
	return "open"


func selectable(id: String) -> bool:
	return spot_state(id) in ["open", "dim", "conquered", "besieged"]


func select(id: String) -> bool:
	if not selectable(id):
		return false
	selected = id
	line = ""  # a refusal's words belong to the spot it was said of
	_redraw()
	return true


## Moves the selection to the selectable spot lying most nearly in `dir` (a positive dot with it; a tie goes to the nearer); nothing when none.
func move(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		return
	var from: Vector2 = WorldLayout.spot(selected).get("place", Vector2.ZERO)
	var best := ""
	var best_dot := 0.0
	var best_dist := 0.0
	for id in WorldLayout.ids():
		if id == selected or not selectable(id):
			continue
		var v: Vector2 = (WorldLayout.spot(id).place as Vector2) - from
		var dot := v.normalized().dot(dir.normalized())
		if dot <= 0.0:
			continue
		var dist := v.length()
		if dot > best_dot + 0.0001 or (absf(dot - best_dot) <= 0.0001 and dist < best_dist):
			best = id
			best_dot = dot
			best_dist = dist
	if best != "":
		UiSound.play(&"ui_hover")
		select(best)


## Enter or the Descend button: refused when the god has nothing for the night (HubStatus.can_descend) or no night waits in the town; else emits "descend".
func press_descend() -> void:
	if not status.can_descend():
		UiSound.play(&"ui_buzz")
		line = status.blocked_line()  # "Nothing to cast", or "Nothing to draft" in the draft mode (GodNight.draft)
		_redraw()
		return
	if GodNight.draw(_slot, selected) == "":
		UiSound.play(&"ui_buzz")
		line = NO_NIGHT
		_redraw()
		return
	if fan_open:
		pick_card(focus)
		return
	open_fan()


## Descend opens the fan: the cards of the night in the chosen town, resting on the god-tier card (the last).
func open_fan() -> void:
	picked = null
	cards = MissionCards.cards(_slot, selected)
	var shown := Battlefield.arg_value(OS.get_cmdline_user_args(), "--fan-ids")
	if shown != "":  # --fan-ids=<id>,<id> (dev only): these cards instead of the night's draw, to look at their paintings
		cards.clear()
		for id in shown.split(","):
			var own := TierBook.board_tier(id)  # 0: a Hunt or the crusade, on the god's own tier
			var at := own if own > 0 else _slot.tier
			cards.append(MissionCard.make(id, at, at, own == 0 and id != CrusadeBook.ID, id == CrusadeBook.ID))
	if cards.is_empty():
		UiSound.play(&"ui_buzz")
		line = NO_NIGHT
		_redraw()
		return
	_fan_names = PackedStringArray()
	_fan_text = []
	_demo_t = -1.0
	_demo_step = 0
	for c in cards:
		var def := GodNight.def_for(_slot, c.id, selected, c.tier)
		_fan_names.append(def.name if def != null and def.name != "" else c.id.capitalize())
		_fan_text.append(card_text(c))
	_fan_size = TarotCard.name_size(_fan_names, TarotCard.name_room(card_rect(0, cards.size()).size.x - 2.0))
	fan_open = true
	focus = cards.size() - 1
	flipped = -1
	choosing = false
	_descended = false
	_choose_t = -1.0
	_build_views()
	if moving and not short:
		_deal_t = 0.0
		_deal_landed = 0
		_advance_views(0.0)
	UiSound.play(&"ui_click")
	_redraw()
	Tips.event(&"fan_open")
	for c in cards:
		if c.tier >= 2:
			Tips.event(&"first_tier2_card")
			break


## The scripted fan timeline (--fan-demo): the deal, hover and flip card 0 and back, hover and flip card 1, pick it. Public paths only.
func _run_demo(delta: float) -> void:
	if not fan_open or views.is_empty():
		return
	if _demo_t < 0.0:
		_demo_t = 0.0
		_demo_step = 0
	_demo_t += delta
	while _demo_step < DEMO_BEATS.size() and _demo_t >= DEMO_BEATS[_demo_step]:
		match _demo_step:
			0:
				_key_focus(0)
				views[0].pointer_x = 0.7
			1, 2:
				flip(0)
			3:
				_key_focus(1)
				views[1].pointer_x = 0.7
			4:
				flip(1)
			5:
				pick_card(1)
		_demo_step += 1


## Folds the fan away without a pick.
func close_fan() -> void:
	fan_open = false
	_demo_t = -1.0
	_demo_step = 0
	_free_views()
	_redraw()


## Takes card `i`: the fan closes and the map says "descend" (`picked` is the night).
func pick_card(i: int) -> void:
	if i < 0 or i >= cards.size() or choosing:
		return
	picked = cards[i]
	UiSound.play(&"card_choose")
	if moving and not short and i < views.size():
		_end_deal()
		choosing = true
		_choose_t = 0.0
		focus = i
		var target := card_rect(0, 1)
		for k in views.size():
			var v := views[k]
			v.pointer_x = -1.0
			v.leaving = k != i
			v.rise_to = target
			if k == i:
				v.flip_to = 0.0
		_ui.move_child(views[i], -1)
		_advance_views(0.0)
		_redraw()
		return
	_finish_pick()


## The fan closes on the picked card and the map says "descend" (once).
func _finish_pick() -> void:
	fan_open = false
	_free_views()
	_redraw()
	if not _descended:
		_descended = true
		action.emit("descend")


## Ends the deal at once (cards face up, at rest); when the pick's rise is running, ends it and says "descend" (only once).
func skip_motion() -> void:
	_end_deal()
	if choosing and not _descended:
		_choose_t = CHOOSE_SECONDS
		_finish_pick()


func _end_deal() -> void:
	if _deal_t < 0.0:
		return
	_deal_t = -1.0
	for v in views:
		v.deal_fly = 1.0
		v.deal_turn = 1.0
		v.flip_k = v.flip_to
	if fan_open:
		_advance_views(0.0)


## Where card `i`'s deal is at deal clock `t`: x the flight 0..1, y the turn 0..1.
static func deal_state(t: float, i: int) -> Vector2:
	var s := t - float(i) * DEAL_STAGGER
	var fly := clampf(s / DEAL_FLY, 0.0, 1.0)
	var turn := 1.0 if s >= DEAL_FLY + DEAL_TURN - 0.00001 else clampf((s - DEAL_FLY) / DEAL_TURN, 0.0, 1.0)
	return Vector2(fly, turn)


static func deal_seconds(n: int) -> float:
	return float(n - 1) * DEAL_STAGGER + DEAL_FLY + DEAL_TURN


## The corner curl 0..1 at hover time `ht`: a bump of CURL_SECONDS from 0.15 s on, repeating every CURL_EVERY.
static func curl_at(ht: float) -> float:
	if ht < 0.15:
		return 0.0
	var u := (fposmod(ht, CURL_EVERY) - 0.15) / CURL_SECONDS
	return sin(u * PI) if u >= 0.0 and u <= 1.0 else 0.0


## The glint's sweep 0..1 in step with the curl (it starts with it, GLINT_SECONDS long), -1 between sweeps.
static func glint_at(ht: float) -> float:
	if ht < 0.15:
		return -1.0
	var u := (fposmod(ht, CURL_EVERY) - 0.15) / GLINT_SECONDS
	return u if u >= 0.0 and u <= 1.0 else -1.0


## What a card says (Mission Cards §3): {type, name, badge, raised, goal, lines (2), pay, traits}. The pay line is honest: Believers follow
## the tier's multiplier, Divine Power (80 x tier + 20 x tier x wishes) follows the tier itself. A tier without profile rows yet shows
## the card's own tier's lines.
func card_text(card: MissionCard) -> Dictionary:
	var def := GodNight.def_for(_slot, card.id, selected, card.tier)
	var lines := ScaleBook.card_lines(card.id, card.tier)
	if lines.is_empty():
		lines = ScaleBook.card_lines(card.id, card.own_tier)
	var two: Array[String] = ["", ""]
	for k in mini(2, lines.size()):
		two[k] = lines[k]
	var goal := def.goal if def != null else ""
	if goal == "":
		goal = String(MissionInfo.entry(card.id, card.tier).get("purpose", ""))
	var mult := TierBook.multiplier(card.tier)
	var pay := "Believers ×%s · Divine Power ×%d" % [_num(mult), card.tier]
	var type := "Lantern Hunt" if card.hunt else TierBook.type_of(card.id)
	if TutorialNight.is_id(card.id):  # the guided first night: its own type and lines (the art and the family stay The Warning's, F26)
		type = "Guided night"
		two = ["One watchman, held at his post", "Unaware town · a guided night"]
	if card.crusade:  # the crusade pays Faith and Divine Power, and costs the town if lost (spec 4)
		type = "Crusade"
		pay = "Faith +%d · Divine Power +%d" % [CrusadeBook.CRUSADE_FAITH * card.tier, GodNight.MAIN_DP * card.tier]
		var muster := def.muster if def != null else null
		two = ["Your %d v their %d" % [muster.host, muster.crusade] if muster != null else "",
			"If lost, the town falls to %d%%" % Conquest.FALL_PERCENT]
	return {
		"type": type,
		"name": def.name if def != null and def.name != "" else card.id.capitalize(),
		"badge": "TIER %s" % _roman(card.tier),
		"raised": "▲ raised from %s" % _roman(card.own_tier) if card.raised else "",
		"goal": goal,
		"lines": two,
		"pay": pay,
		"traits": MissionCards.trait_defs(card, _slot),
	}


static func _num(x: float) -> String:
	return str(int(x)) if is_equal_approx(x, roundf(x)) else str(x)


## Where card `i` of `n` lies on the page, face up: up to five fit side by side, centred on FAN_CY, in whole units.
static func card_rect(i: int, n: int) -> Rect2:
	var w := floorf(minf(FRONT_MAX_W, (640.0 - 2.0 * CARD_MARGIN - FAN_GAP * float(n - 1)) / float(maxi(n, 1))))
	var h := roundf(w * TarotCard.TAROT)
	var total := w * float(n) + FAN_GAP * float(n - 1)
	return Rect2(roundf(320.0 - total * 0.5) + float(i) * (w + FAN_GAP), roundf(FAN_CY - h * 0.5), w, h)


## Where card `i`'s back lies when it is turned over: BACK_SIZE on the front's centre, kept inside the page's margins.
static func card_back_rect(i: int, n: int) -> Rect2:
	var c := card_rect(i, n).get_center()
	var x := clampf(roundf(c.x - BACK_SIZE.x * 0.5), CARD_MARGIN, 640.0 - CARD_MARGIN - BACK_SIZE.x)
	return Rect2(x, roundf(c.y - BACK_SIZE.y * 0.5), BACK_SIZE.x, BACK_SIZE.y)


## Where card `i`'s pay lines (Believers, Divine Power) are on its back.
static func card_pay_rect(i: int, n: int) -> Rect2:
	return TarotCard.back_layout(card_back_rect(i, n)).pay


## Where card `i`'s DESCEND button is on its back.
static func card_descend_rect(i: int, n: int) -> Rect2:
	return TarotCard.back_layout(card_back_rect(i, n)).descend


## Where card `i`'s tier medallion (the numeral) is on its front.
func card_badge_rect(i: int, n: int) -> Rect2:
	return TarotCard.front_layout(card_rect(i, n), _fan_names[i] if i < _fan_names.size() else "").medallion


## The card under a frame point, or -1: the turned-over card's back first (it lies over its neighbours), then the fronts.
func card_at(point: Vector2) -> int:
	if flipped >= 0 and flipped < cards.size() and card_back_rect(flipped, cards.size()).has_point(point):
		return flipped
	if focus >= 0 and focus < views.size() and views[focus].drawn_rect().has_point(point):
		return focus  # the focused card is drawn lifted and grown: its drawn rect counts as well as its resting one
	for i in cards.size():
		if card_rect(i, cards.size()).has_point(point):
			return i
	return -1


## 0 when the mission was played (a loss counts), 1 an intact seal, 2 a seal cracked by a flip this session.
func seal_state(i: int) -> int:
	if i < 0 or i >= cards.size() or _slot.bests.has(cards[i].id):
		return 0
	return 2 if _cracked.has("%d:%s" % [_slot.index, cards[i].id]) else 1


## A flip's seconds: none in headless and scripted runs (they flip at once).
func _flip_time() -> float:
	if not moving:
		return 0.0
	if choosing:
		return CHOOSE_TURN
	return FLIP_SHORT if short else FLIP_SECONDS


## Turns card `i` over, or back when it is the turned one; another turned card turns back first. Cracks the seal.
func flip(i: int) -> void:
	if i < 0 or i >= cards.size() or i >= views.size():
		return
	focus = i
	if flipped >= 0 and flipped < views.size():
		views[flipped].flip_to = 0.0
	if flipped == i:
		flipped = -1
	else:
		flipped = i
		views[i].flip_to = 1.0
		_cracked["%d:%s" % [_slot.index, cards[i].id]] = true
		views[i].set_face(_face(i))
	UiSound.play(&"card_flip")
	_stack_views()
	_advance_views(0.0)
	_redraw()
	if flipped == i and not _flipped_once:
		_flipped_once = true
		Tips.event(&"card_flipped")


## Turns the turned card back without a sound (the arrows move on).
func _turn_back() -> void:
	if flipped >= 0 and flipped < views.size():
		views[flipped].flip_to = 0.0
	flipped = -1


## Keyboard focus moves to card `i`: the old card turns back, no card keeps the pointer's shine, the views follow at once.
func _key_focus(i: int) -> void:
	_turn_back()
	focus = i
	for v in views:
		v.pointer_x = -1.0
	_advance_views(0.0)
	_redraw()


func _face(i: int) -> Dictionary:
	var tx: Dictionary = _fan_text[i] if i < _fan_text.size() else card_text(cards[i])
	var f := TarotCard.face(cards[i], _fan_names[i], tx, _slot.type, seal_state(i) > 0, seal_state(i) == 2)
	f.merge(TarotCard.marks(_slot, cards[i].id, selected), true)
	f["name_size"] = _fan_size
	f["wrap_w"] = card_rect(i, cards.size()).size.x  # the lettering keeps its resting wrap while the card is lit and grown
	return f


func _build_views() -> void:
	_free_views()
	var n := cards.size()
	for i in n:
		var v := TarotCardView.new().setup(_face(i), i)
		v.place(card_rect(i, n), card_back_rect(i, n))
		_ui.add_child(v)
		views.append(v)
	_advance_views(0.0)


func _free_views() -> void:
	for v in views:
		if is_instance_valid(v):
			if v.get_parent() != null:
				v.get_parent().remove_child(v)
			v.queue_free()
	views.clear()
	flipped = -1
	_deal_t = -1.0


## A card_deal swish for each card whose flight has just ended (they land DEAL_STAGGER apart).
func _play_landings() -> void:
	while _deal_landed < views.size() and _deal_t - float(_deal_landed) * DEAL_STAGGER >= DEAL_FLY:
		_deal_landed += 1
		UiSound.play(&"card_deal")


func _advance_views(delta: float) -> void:
	if _deal_t >= 0.0 and delta > 0.0:
		_deal_t += delta
		_play_landings()
		if _deal_t >= deal_seconds(views.size()):
			_end_deal()
	if _deal_t >= 0.0:
		for i in views.size():
			var d := deal_state(_deal_t, i)
			views[i].deal_fly = d.x
			views[i].deal_turn = d.y
	for i in views.size():
		var v := views[i]
		v.lit_goal = 1.0 if i == focus else 0.0
		if i != focus:
			v.pointer_x = -1.0  # only the focused card carries the pointer's shine
		v.covered = flipped >= 0 and i != flipped
		v.advance(delta, _flip_time())
	if choosing and _choose_t >= 0.0 and delta > 0.0:
		_choose_t += delta
		var k := clampf(_choose_t / CHOOSE_SECONDS, 0.0, 1.0)
		for v in views:
			v.choose_k = k
		if k >= 1.0:
			_finish_pick()


## The turned card lies over its neighbours; the rest keep their order.
func _stack_views() -> void:
	for i in views.size():
		if i != flipped:
			_ui.move_child(views[i], -1)
	if flipped >= 0 and flipped < views.size():
		_ui.move_child(views[flipped], -1)


## The Back tab, on the frame's bottom left.
func back_rect() -> Rect2:
	return BACK


## The Descend seal, on the info card.
func descend_rect() -> Rect2:
	return Rect2(PLATE.end.x - 56.0, PLATE.position.y + 7.0, 46.0, 52.0)


## What the plate says of a spot: an open town its name, percent and believers (and "Conquered"); a locked one its name and what opens it; a
## sealed one its name and that it is beyond reach.
func info_lines(id: String) -> PackedStringArray:
	var out := PackedStringArray([WorldLayout.name_of(id)])
	match spot_state(id):
		"sealed":
			out.append(SEALED_LINE)
		"locked":
			out.append(LOCK_LINE % [Conquest.UNLOCK_PERCENT, Conquest.town_name(Conquest.opener_of(id))])
		_:
			out.append("%d%%" % Conquest.percent_of(_slot, id))
			out.append("%d / %d believers" % [Conquest.count_of(_slot, id), Conquest.population(id)])
			var crusade := crusade_line(id)
			if crusade != "":
				out.append(crusade)  # the crusade's word replaces "Conquered": a besieged town is not conquered while it waits (CW4)
			elif Conquest.conquered(_slot, id):
				out.append("Conquered")
	return out


## "" (none planned or not an open town), "held", "warned" or "besieged": where the town's crusade stands (Conquest.crusade_state).
func crusade_state(id: String) -> String:
	if not WorldLayout.is_town(id) or not Conquest.is_open(_slot, id):
		return ""
	return Conquest.crusade_state(_slot, id)


## The plate's crusade line (spec 3.2): "Held - the next crusade in N nights", "Crusade marches on <town> in N nights", "Crusade at the gates of
## <town>"; "" when no crusade is planned.
func crusade_line(id: String) -> String:
	var state := crusade_state(id)
	if state == "":
		return ""
	return HubStatus.crusade_words(_slot, id, true, true)


## The same line as the plate has room for it, the town left out (the plate's heading is the town): "Crusade at the gates", "Crusade in N
## nights", "Next crusade in N nights".
func crusade_plate_line(id: String) -> String:
	var left := GodSlot.nights_text(Conquest.nights_to_crusade(_slot, id))
	match crusade_state(id):
		"besieged": return "Crusade at the gates"
		"warned": return "Crusade in %s" % left
		"held": return "Next crusade in %s" % left
	return ""


## "Brings a siege tower", "Brings a catapult and riders": the plate's tool row, in the short list form ("Brings siege tower, catapult") and then with the tower's
## "siege" dropped when the words would not fit `room` (the plate's full width by default).
static func brings_text(tools: PackedStringArray, room := PLATE.size.x - 28.0) -> String:
	var words := "Brings %s" % HubStatus.tools_words(tools)
	if UiTheme.width(words, UiTheme.SIZE_SMALL) <= room:
		return words
	words = "Brings %s" % HubStatus.tools_list(tools)
	if UiTheme.width(words, UiTheme.SIZE_SMALL) <= room:
		return words
	return words.replace("siege tower", "tower")


## The plate's leader row (Crusade War 3, spec 8.5): "Led by <name>, the <Temperament>" or the longest shorter form that fits `room`.
static func leader_text(commander: String, p_name: String, room: float) -> String:
	var forms := WarCommander.led_forms(commander, p_name)
	for f in forms:
		if UiTheme.width(f, UiTheme.SIZE_SMALL) <= room:
			return f
	return forms[forms.size() - 1]


## The width a row has beside the Descend seal, and the width a row above its top has (row 0 of the crusade plate).
func seal_room() -> float:
	return descend_rect().position.x - (PLATE.position.x + 18.0) - 2.0


func full_room() -> float:
	return PLATE.end.x - 10.0 - (PLATE.position.x + 18.0)


## Halcyon's level at a crusade town, written beside its name on the plate: "2nd crusade"; "" when none is planned there.
func crusade_level_text(id: String) -> String:
	return "%s crusade" % HubStatus.ordinal(CrusadeBook.level_of(_slot, id)) if crusade_state(id) != "" else ""


## The rows a crusade town's plate adds (Crusade War 2, spec 6.6, no hidden losses; Crusade War 3, spec 8.5): who leads Halcyon (the one row clear of the
## seal), what it brings (only when it brings a tool), the crusade's state, the veterans and the banners taken, what each fall costs, and what the town pays
## (Halcyon's level stands beside the name). Short forms: the plate is narrow, and it grows no taller than five rows (the town's spot ends above it): a
## muster with a tool has no pay row, and a besieged one says "Besieged: pays no Faith" in the state's place. [] for a town with no crusade planned.
func crusade_plate_rows(id: String) -> Array:
	var state := crusade_state(id)
	if state == "":
		return []
	var muster := CrusadeBook.muster_for(_slot, id)
	var rows: Array = []
	rows.append([leader_text(muster.commander, muster.commander_name, full_room()), ""])
	if not muster.tools.is_empty():
		rows.append([brings_text(muster.tools, seal_room()), "red"])
	var night := night_lines(id)
	if state == "besieged" and not muster.tools.is_empty():
		rows.append([BESIEGED_LINE, "red"])
	else:
		rows.append([crusade_plate_line(id), "soft" if state == "held" else "red"])
	rows.append(["%s, %s" % [HubStatus.counted(muster.veterans, "veteran"), HubStatus.counted(int(_slot.trophies.get(id, 0)), "banner")], ""])
	rows.append([HubStatus.fallen_words(seal_room()), ""])
	if rows.size() < 5:
		var pay := _second_row(id, night) if state != "besieged" else [night[1] if night.size() >= 2 else "", "soft"]
		if String(pay[0]) != "":
			rows.append(pay)
	return rows


## The plate's rectangle for the town chosen: PLATE, grown upward by a row for each crusade row beyond the usual two.
func plate_rect(id: String) -> Rect2:
	var top := maxf(PLATE.position.y - PLATE_ROW * float(_extra_rows(id)), PLATE_TOP_MIN)
	return Rect2(PLATE.position.x, top, PLATE.size.x, PLATE.end.y - top)


## How many rows the crusade adds to the usual two lower rows of the plate of `id`.
func _extra_rows(id: String) -> int:
	return maxi(crusade_plate_rows(id).size() - 2, 0)


## The baseline of the plate's head row (the town's name) and of its people line: the content hangs from the bottom of the plate, so a taller plate
## puts them higher by a row each, whatever the top margin the cap leaves.
func plate_head_y(id: String) -> float:
	return PLATE.position.y + 19.0 - PLATE_ROW * float(_extra_rows(id))


## Where plate row `k` (0 = the first below the people line) of town `id` is written: {"y" the baseline, "room" the width it may take}. Beside the Descend
## seal a row has only the room left of it; a row clear of the seal's height may run to the plate's right margin.
func plate_row_at(id: String, k: int) -> Dictionary:
	var r := plate_rect(id)
	var y := PLATE.position.y + 42.0 + PLATE_ROW * float(k - _extra_rows(id))
	var left := r.position.x + 18.0
	var seal := descend_rect()
	var seal_top := seal.get_center().y - 19.5
	var beside := y + 2.0 > seal_top
	return {"y": y, "room": (seal.position.x - left) if beside else (r.end.x - 10.0 - left)}


## The tools the crusade at `id` brings, as its muster can man them (the one answer, CrusadeBook.muster_for); none unless a crusade is planned there.
func tools_of(id: String) -> PackedStringArray:
	if crusade_state(id) == "":
		return PackedStringArray()
	return CrusadeBook.muster_for(_slot, id).tools


## The crossed-swords symbol beside a town (CW33): {"shown": a crusade is warned or at the gates, "animated": it is at the gates, "phase":
## 0..1 of the SWORDS_LOOP cycle (it runs with the map's time and wraps; 0 when still), "tools": what it brings (a glyph each under the swords)}.
## Never shown for a held town, a sealed or locked spot.
func battle_symbol(id: String) -> Dictionary:
	var state := crusade_state(id)
	var animated := state == "besieged"
	var shown := animated or state == "warned"
	return {"shown": shown, "animated": animated, "phase": fposmod(_t / SWORDS_LOOP, 1.0) if animated else 0.0,
		"tools": tools_of(id) if shown else PackedStringArray()}


## The glyph cells under the swords of `id` for `n` tools: GLYPH squares, centred under the medallion, one beside the other.
static func glyph_cells(id: String, n: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var box := symbol_rect(id)
	var total := GLYPH * float(n) + GLYPH_GAP * float(maxi(n - 1, 0))
	for i in n:
		out.append(Rect2(roundf(box.get_center().x - total * 0.5) + float(i) * (GLYPH + GLYPH_GAP), box.end.y + 1.0, GLYPH, GLYPH))
	return out


## Where the symbol sits: the SWORDS_BOX square beside the town's name ribbon, to its right, else its left, else under it -- the first place that is on
## the vellum and clear of every other spot's picture and ribbon, the plate, the title and the buttons. Worked out once per town.
static func symbol_rect(id: String) -> Rect2:
	var font_id := bold().get_instance_id()
	if font_id != _symbol_font:  # the cache holds only for the font it was worked out with
		_symbol_at.clear()
		_symbol_font = font_id
	if _symbol_at.has(id):
		return _symbol_at[id]
	var rib := name_ribbon(id, bold_width(WorldLayout.name_of(id).to_upper(), NAME_SIZE))
	var y := roundf(rib.get_center().y - SWORDS_BOX * 0.5)
	var options: Array[Rect2] = [Rect2(rib.end.x + 2.0, y, SWORDS_BOX, SWORDS_BOX), Rect2(rib.position.x - 2.0 - SWORDS_BOX, y, SWORDS_BOX, SWORDS_BOX),
		Rect2(roundf(rib.get_center().x - SWORDS_BOX * 0.5), rib.end.y + 26.0, SWORDS_BOX, SWORDS_BOX)]
	var pick := options[0]
	for r in options:
		if _symbol_clear(id, r):
			pick = r
			break
	_symbol_at[id] = pick
	return pick


static var _symbol_at := {}
static var _symbol_font := 0


static func _symbol_clear(id: String, box: Rect2) -> bool:
	var r := box.merge(Rect2(box.position.x, box.end.y, box.size.x, GLYPH + 2.0))  # the swords and the glyph row under them (two tools at most)
	if not WorldLayout.LAND.encloses(r) or r.intersects(PLATE_TALL) or r.intersects(BACK.grow(4.0)):
		return false
	if r.intersects(Rect2(WorldLayout.TITLE_AT - Vector2(120.0, 14.0), Vector2(240.0, 20.0))):
		return false
	for other in WorldLayout.ids():
		if other == id:
			continue
		var orib := name_ribbon(other, bold_width(WorldLayout.name_of(other).to_upper(), NAME_SIZE)) if WorldLayout.is_town(other) else WorldLayout.ribbon(other)
		if r.intersects(orib) or r.intersects(WorldLayout.spot_rect(other)):
			return false
	return true


## The swords' pose at `phase` (0..1 of the loop): {"angle": the half-angle of the blades in radians (negative splayed apart, positive crossed),
## "spark": 0..1 the flash where they meet}. Apart and winding up, a fast blow that overshoots the cross, a recoil, then the swing back apart.
static func sword_pose(phase: float) -> Dictionary:
	var p := fposmod(phase, 1.0)
	var angle := SWORD_REST
	if p < 0.35:
		angle = lerpf(SWORD_REST, SWORD_WIND, smoothstep(0.0, 0.35, p))
	elif p < 0.50:
		var u := (p - 0.35) / 0.15
		angle = lerpf(SWORD_WIND, SWORD_BLOW, u * u)
	elif p < 0.60:
		angle = lerpf(SWORD_BLOW, SWORD_CROSS, smoothstep(0.0, 1.0, (p - 0.50) / 0.10))
	else:
		angle = lerpf(SWORD_CROSS, SWORD_REST, smoothstep(0.0, 1.0, (p - 0.60) / 0.40))
	var spark := clampf(1.0 - (p - 0.48) / 0.24, 0.0, 1.0) if p >= 0.48 else 0.0
	return {"angle": angle, "spark": spark}


## The town plate's line for a due Hunt. Short: the row shares its width with the descend seal, and the longest Hunt name must stand whole.
const HUNT_LINE := "Hunt: %s"


## What Descend would give in a town, for the card: the night drawn there, and what the town is worth. Empty for a spot that is no
## open town.
func night_lines(id: String) -> PackedStringArray:
	if _night_memo.has(id):
		return _night_memo[id]
	var out := PackedStringArray()
	if not WorldLayout.is_town(id) or not Conquest.is_open(_slot, id):
		_night_memo[id] = out
		return out
	var drawn := drawn_in(id)
	if drawn == "":
		out.append("The Hunt is abroad" if not GodNight.hunt_for(_slot).is_empty() else NO_NIGHT)
	elif Conquest.besieged(_slot, id):  # the crusade is the night, and a besieged town pays no Faith (CW3, CW4)
		out.append("The crusade: %s" % Conquest.town_name(id))
		out.append(BESIEGED_LINE)
		_night_memo[id] = out
		return out
	elif GodNight.is_hunt(drawn):
		var def := GodNight.def_for(_slot, drawn, id)
		out.append(HUNT_LINE % (def.name if def != null and def.name != "" else drawn.capitalize()))
	else:
		out.append("Tonight: choose one of %d" % MissionCards.cards(_slot, id).size())
	out.append(("Conquered: +%d Faith" if Conquest.conquered(_slot, id) else "When conquered: +%d Faith") % Conquest.CONQUER_FAITH)
	_night_memo[id] = out
	return out


## The plate's two lower rows as [text, kind] ("red", "soft" or ""): the night and what it pays, or, where a crusade is planned, its line with
## the night (held: after it, soft; warned: before it, red; besieged: the crusade's line and that the town pays no Faith, both of them).
func plate_rows(id: String) -> Array:
	var night := night_lines(id)
	var rows: Array = []
	var crusade := crusade_plate_line(id)
	match crusade_state(id):
		"besieged":
			rows.append([crusade, "red"])
			if night.size() >= 2:
				rows.append([night[1], "soft"])
			return rows
		"warned":
			rows.append([crusade, "red"])
			rows.append(_second_row(id, night))
			return rows
		"held":
			rows.append(_second_row(id, night))
			rows.append([crusade, "soft"])
			return rows
	if night.size() >= 1:
		rows.append([night[0], "red" if hunt_due(id) else ""])
	if night.size() >= 2:
		rows.append([night[1], "soft"])
	return rows


## The plate's other row beside a crusade line (the plate has room for two): what the town pays (`night[1]`: Faith when conquered), or, when the
## Lantern hunts there, the Hunt, which must not be hidden. ("Tonight: choose one of N" gives way: Descend opens the cards.)
func _second_row(id: String, night: PackedStringArray) -> Array:
	if hunt_due(id) and night.size() >= 1:
		return [night[0], "red"]
	if night.size() >= 2:
		return [night[1], "soft"]
	return [night[0] if night.size() >= 1 else "", ""]


## True when the night drawn in a town is a Lantern Hunt.
func hunt_due(id: String) -> bool:
	return WorldLayout.is_town(id) and Conquest.is_open(_slot, id) and GodNight.is_hunt(drawn_in(id))


## The mouse at a frame point: which spot (its picture or its ribbon) and which button lie under it.
func hover(point: Vector2) -> void:
	if choosing:
		return
	if fan_open:
		var over := card_at(point)
		for i in views.size():
			var rect := card_back_rect(i, cards.size()) if i == flipped else card_rect(i, cards.size())
			views[i].pointer_x = clampf((point.x - rect.position.x) / maxf(rect.size.x, 1.0), 0.0, 1.0) if i == over else -1.0
		if over >= 0 and over != focus:
			focus = over
			UiSound.play(&"ui_hover")
		_advance_views(0.0)
		_redraw()
		return
	var spot := WorldLayout.at(point)
	if spot == "":
		for id in WorldLayout.ids():
			if WorldLayout.ribbon(id).grow(3.0).has_point(point):
				spot = id
	var button := ""
	if descend_rect().has_point(point):
		button = "descend"
	elif back_rect().has_point(point):
		button = "back"
	if spot != hovered or button != hovered_button:
		hovered = spot
		hovered_button = button
		_redraw()


## A left click at a frame point.
func click(point: Vector2) -> void:
	if busy():
		return
	var dealing := _deal_t >= 0.0
	if choosing or dealing:
		skip_motion()  # a click during the deal ends it, one during the rise skips it; the click is then handled as usual
		if choosing:
			return
	if fan_open:
		var hit := card_at(point)
		if hit < 0:
			if not dealing:  # a missed click during the deal only skips it
				close_fan()
		elif hit == flipped and card_descend_rect(hit, cards.size()).has_point(point):
			pick_card(hit)
		else:
			flip(hit)
		return
	if back_rect().has_point(point):
		UiSound.play(&"ui_click")
		action.emit("back")
		return
	if descend_rect().has_point(point):
		_press = 0.14
		press_descend()
		return
	var id := WorldLayout.at(point)
	if id == "":
		for other in WorldLayout.ids():
			if WorldLayout.ribbon(other).grow(3.0).has_point(point):
				id = other
	if id == "":
		return
	if id == selected:
		press_descend()
	elif selectable(id):
		UiSound.play(&"ui_hover")
		select(id)
	else:
		UiSound.play(&"ui_buzz")


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if busy():
		return
	if choosing or _deal_t >= 0.0:
		skip_motion()
		if choosing:
			return
	if fan_open:
		match event.physical_keycode:
			KEY_LEFT:
				_key_focus(maxi(focus - 1, 0))
			KEY_RIGHT:
				_key_focus(mini(focus + 1, cards.size() - 1))
			KEY_SPACE: flip(focus)
			KEY_ENTER, KEY_KP_ENTER: pick_card(flipped if flipped >= 0 else focus)  # the turned card is the one being read
			KEY_ESCAPE: close_fan()
		return
	match event.physical_keycode:
		KEY_LEFT: move(Vector2.LEFT)
		KEY_RIGHT: move(Vector2.RIGHT)
		KEY_UP: move(Vector2.UP)
		KEY_DOWN: move(Vector2.DOWN)
		KEY_ENTER, KEY_KP_ENTER: press_descend()
		KEY_ESCAPE: action.emit("back")


func _on_blocker_input(event: InputEvent) -> void:
	if not (event is InputEventMouse):
		return
	var e := event.duplicate() as InputEventMouse
	e.position = (event.position - _ui.position) / maxf(_ui.scale.x, 0.0001)
	_on_gui_input(e)


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover(event.position)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(event.position)


func _redraw() -> void:
	for c: Control in [_ui, _fx, _glow, _top]:
		if c != null:
			c.queue_redraw()


# --- drawing -------------------------------------------------------------------------------------------------------------------------------

## The god's colour (gold for a type without one).
func god_color() -> Color:
	return GOD_COL.get(_slot.type, UiTheme.COL_GOLD)


## The colours of the god's hold on the land: the wash and its inked border. Ruin's is an ember with a scorched edge (its orange is the
## vellum's own colour).
func faith_colors() -> Array:
	if _slot.type == "ruin":
		return [Color(0.78, 0.13, 0.05), Color(0.07, 0.03, 0.02)]
	var god := god_color()
	return [god, god.darkened(0.62)]


## How far a town's faith reaches over the land, in page units, for the part (0..1) of its people that believe.
static func faith_reach(part: float) -> float:
	return 0.0 if part <= 0.0 else 34.0 + 130.0 * part


## Tells the faith shader each open town's place and reach.
func _set_faith() -> void:
	var mat := _faith.material as ShaderMaterial
	var towns := PackedVector3Array()
	for id in WorldLayout.ids():
		if WorldLayout.is_town(id) and Conquest.is_open(_slot, id):
			var p: Vector2 = WorldLayout.spot(id).place
			towns.append(Vector3(p.x, p.y, faith_reach(float(Conquest.percent_of(_slot, id)) / 100.0)))
	while towns.size() < 4:
		towns.append(Vector3.ZERO)
	var cols := faith_colors()
	mat.set_shader_parameter("towns", towns)
	mat.set_shader_parameter("fill", cols[0])
	mat.set_shader_parameter("edge", cols[1])
	mat.set_shader_parameter("land", piece("land"))
	mat.set_shader_parameter("time", 0.0)


## How much of a spot's fog is left: 1 for a sealed spot, less for a locked town, 0 for an open one; a newly opened town's burns away.
func fog_of(id: String) -> float:
	match spot_state(id):
		"sealed": return 1.0
		"locked": return 0.7
	if _reveal.has(id):
		return 0.7 * (1.0 - smoothstep(0.0, 1.0, float(_reveal[id]) / REVEAL_SECONDS))
	return 0.0


## Starts loading the map's art on other threads, so the first map of a session does not stop to read it (the Chamber may call this
## when the room comes up). Asking twice, or never, is harmless.
static func prewarm() -> void:
	if _prewarmed or DisplayServer.get_name() == "headless":
		return
	_prewarmed = true
	var paths := PackedStringArray(["res://src/game/ui/world_faith.gdshader", NAME_FONT])
	for name: String in PIECES:
		paths.append(ChamberArt.DIR + name + ".png")
	for path in paths:
		if ResourceLoader.exists(path):
			ResourceLoader.load_threaded_request(path)
	_warm_pipelines()


## Draws one near-invisible pixel through the faith shader and through an additive material for a few frames, so the renderer builds
## their pipelines now and not on the map's first frame (as the Chamber does for its own shader).
static func _warm_pipelines() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null or not ResourceLoader.exists("res://src/game/ui/world_faith.gdshader"):
		return
	var layer := CanvasLayer.new()
	layer.name = "WorldMapWarm"
	layer.layer = 10
	var faith := ShaderMaterial.new()
	faith.shader = load("res://src/game/ui/world_faith.gdshader")
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var x := 0.0
	for mat: Material in [faith, add]:
		for filter: int in [CanvasItem.TEXTURE_FILTER_LINEAR, CanvasItem.TEXTURE_FILTER_NEAREST]:
			var dot := ColorRect.new()
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.position = Vector2(x, 0.0)
			dot.size = Vector2.ONE
			dot.color = Color(0.0, 0.0, 0.0, 0.004)
			dot.texture_filter = filter
			dot.material = mat
			layer.add_child(dot)
			x += 1.0
	var warm := Warm.new()
	warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warm.position = Vector2(8.0, 0.0)
	warm.size = Vector2(2.0, 2.0)
	warm.clip_contents = true
	warm.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(warm)
	tree.root.add_child.call_deferred(layer)


## The second part of the warm-up: once the map's pictures have loaded, it draws each of them and the map's lettering once, clipped to a
## near-invisible corner, so their first upload and the letters' first drawing are not paid on the map's first frame. Then it removes
## the warm-up layer.
class Warm extends Control:
	var _shown := 0
	var _waited := 0.0

	func _process(delta: float) -> void:
		var t__ := BPX153.begin()
		_process__raw(delta)
		BPX153.add(&"p:world_map/in", t__)


	func _process__raw(delta: float) -> void:
		_waited += delta
		if _shown == 0:
			for name: String in WorldMap.PIECES:
				var path := ChamberArt.DIR + name + ".png"
				if ResourceLoader.exists(path) and ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS and _waited < 10.0:
					return  # still reading
			WorldMap._warm_sea()
			WorldMap._warm_nights()
		_shown += 1
		queue_redraw()
		if _shown > 3:
			get_parent().queue_free()

	func _draw() -> void:
		var t__ := BPX153.begin()
		_draw__raw()
		BPX153.add(&"d:world_map/in", t__)
		BPX153.count(&"nd:world_map/in")


	func _draw__raw() -> void:
		if _shown == 0:
			return
		var faint := Color(1.0, 1.0, 1.0, 0.004)
		for name: String in WorldMap.PIECES:
			var tex := ChamberArt.texture(name)
			if tex != null:
				draw_texture_rect(tex, Rect2(0.0, 0.0, 2.0, 2.0), false, faint)
		var letters := "ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz 0123456789 %/:+"
		for size: int in [WorldMap.NAME_SIZE, WorldMap.HEAD_SIZE]:
			draw_string(WorldMap.bold(), Vector2(0.0, 2.0), letters, HORIZONTAL_ALIGNMENT_LEFT, -1, WorldMap.bold_px(size), faint)
		draw_string(UiTheme.font_for(UiTheme.SIZE_SMALL), Vector2(0.0, 2.0), letters, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.px(UiTheme.SIZE_SMALL), faint)


## Asks for a night in each town once, for a throw-away god: the first asking builds the mission tables, which the map's first frame
## would otherwise wait for.
static func _warm_nights() -> void:
	var god := GodSlot.make(1, "ruin", 1)
	for town in Conquest.towns():
		var drawn := GodNight.draw(god, town)
		if drawn != "":
			GodNight.def_for(god, drawn, town)
	HubStatus.new(god).can_descend()


## Finds the sea's glints ahead of the first map.
static func _warm_sea() -> void:
	if not _sparks.is_empty():
		return
	var probe := WorldMap.new()
	probe._find_sea()
	probe.free()


## A cut-out of the map's art (assets/chamber/map/), or null when it is not painted yet.
static func piece(name: String) -> Texture2D:
	return ChamberArt.texture("map/" + name)


## A round stain texture: `flat` keeps its strength to past half its radius (fog); the other falls away from the middle (light);
## `inside_out` is clear in the middle and full at the rim (the dusk around the chosen town).
static func _disc(flat: bool, inside_out := false) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.0 if inside_out else 1.0))
	g.set_color(1, Color(1, 1, 1, 1.0 if inside_out else 0.0))
	if inside_out:
		g.add_point(0.45, Color(1, 1, 1, 0.0))
	else:
		g.add_point(0.55 if flat else 0.5, Color(1, 1, 1, 0.82 if flat else 0.45))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


static func _soft() -> Texture2D:
	if _blob == null:
		_blob = _disc(false)
	return _blob


## A flat-topped stain (the night on a sealed land).
static func _wash(on: CanvasItem, c: Vector2, size: Vector2, col: Color) -> void:
	if _flat == null:
		_flat = _disc(true)
	on.draw_texture_rect(_flat, Rect2(c - size * 0.5, size), false, col)


## A soft round stain of `col`, `size` across, about `c`.
static func _stain(on: CanvasItem, c: Vector2, size: Vector2, col: Color) -> void:
	on.draw_texture_rect(_soft(), Rect2(c - size * 0.5, size), false, col)


## The map's lettering face (Jersey 10: its C, G and O read apart, which Pixelify Sans's do not), for town names, the title and the
## card's heading; drawn like the pixel font, with every smoothing trick off. The pixel font when the file is missing.
static func bold() -> Font:
	if UiTheme.lettering == UiTheme.STORY:
		return UiTheme.font_for(HEAD_SIZE)
	if _bold == null:
		if ResourceLoader.exists(NAME_FONT):
			var f: FontFile = load(NAME_FONT)
			f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			f.hinting = TextServer.HINTING_NONE
			f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			_bold = f
		else:
			_bold = UiTheme.font_for(NAME_SIZE)
	return _bold


static func bold_width(s: String, size: int) -> float:
	return bold().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, bold_px(size)).x


## The size bold() is drawn at for lettering of `size`: Almendra is wider than Jersey 10, so a step smaller.
static func bold_px(size: int) -> int:
	return size - 1 if UiTheme.lettering == UiTheme.STORY else size


## The painting. It is drawn with mipmaps and a linear filter, so it is smooth at any window without resampling it here (that froze the
## map's first frame).
func _painting() -> Texture2D:
	if _sparks.is_empty():
		_find_sea()
	return ChamberArt.texture("map")


## Where the sea glints: a fixed scatter of points on water (the land mask is black there), away from the vellum's edge.
func _find_sea() -> void:
	var land := piece("land")
	var img := land.get_image() if land != null else null
	if img == null:
		_sparks.append(Vector2(-10.0, -10.0))  # no mask: one glint off the page, so this is not asked again
		return
	if img.is_compressed():
		img.decompress()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tries := 0
	var inner := WorldLayout.LAND.grow(-10.0)
	while _sparks.size() < 46 and tries < 4000:
		tries += 1
		var p := Vector2(rng.randf_range(inner.position.x, inner.end.x), rng.randf_range(inner.position.y, inner.end.y))
		if img.get_pixel(int(p.x / 640.0 * img.get_width()), int(p.y / 360.0 * img.get_height())).r < 0.12:
			_sparks.append(p)
	if _sparks.is_empty():
		_sparks.append(Vector2(-10.0, -10.0))


func _draw_ui() -> void:
	if _rise < 0.0 and _sink < 0.0:  # while the page moves, the sheet under it is the backdrop
		_ui.draw_rect(UiScale.backdrop(_ui), WOOD)
	var page := Rect2(0.0, 0.0, 640.0, 360.0)
	var tex := _painting()
	if tex != null:
		_ui.draw_texture_rect(tex, page, false)
	else:
		_ui.draw_rect(WorldLayout.LAND, ChamberArt.greybox_color("table").lerp(Color(0.22, 0.30, 0.22), 0.7))
		_ui.draw_rect(WorldLayout.LAND, UiTheme.COL_GOLD_DARK, false, 1.0)


## A point on the bent way `r` at u (0..1).
static func _route_point(r: Dictionary, u: float) -> Vector2:
	var a: Vector2 = WorldLayout.spot(r.from).place
	var b: Vector2 = WorldLayout.spot(r.to).place
	var v: Vector2 = r.via
	return a.lerp(v, u).lerp(v.lerp(b, u), u)


## How much of the road to `id` is inked: all of an open town's, the near part of a locked one's, growing while its fog burns.
func road_part(id: String) -> float:
	if _reveal.has(id):
		return lerpf(0.4, 1.0, smoothstep(0.0, 1.0, float(_reveal[id]) / REVEAL_SECONDS))
	return 1.0 if Conquest.is_open(_slot, id) else 0.4


## Dashes of ink along a road's way, as far as `part` of its length.
func _draw_road(points: Array, part: float) -> void:
	var total := 0.0
	for i in range(1, points.size()):
		total += (points[i] as Vector2).distance_to(points[i - 1])
	var reach := total * part
	var walked := 0.0
	for i in range(1, points.size()):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var seg := a.distance_to(b)
		var at := fposmod(-walked, 6.5)  # dashes 4 long, 2.5 apart, unbroken across the bends
		while at < seg:
			var from := maxf(at, 0.0)
			var to := minf(at + 4.0, seg)
			if walked + from >= reach:
				return
			to = minf(to, reach - walked)
			if to > from:
				var fade := 1.0 if part >= 1.0 else clampf((reach - walked - from) / 30.0, 0.0, 1.0)
				_fx.draw_line(a.lerp(b, from / seg), a.lerp(b, to / seg), Color(0.30, 0.17, 0.07, 0.9 * fade), 1.6, true)
			at += 6.5
		walked += seg


## The cloud banks over a spot, back row first: [texture index, middle, width] each: a few large banks of uneven size, overlapping.
## A sealed spot is covered; `ring` leaves the middle open (a locked town shows through its cloud). The spot's ribbon is left in sight.
static func cloud_bank(id: String, ring := false) -> Array:
	var p: Vector2 = WorldLayout.spot(id).place
	var span: Vector2 = WorldLayout.span(id)
	var w := clampf(span.x * 2.5, 84.0, 124.0)
	var step := Vector2(w * 0.50, w * 0.21)
	var cols := maxi(2, int(round(span.x * (2.3 if ring else 2.9) / step.x)))
	var rows := maxi(3, int(round(span.y * (2.1 if ring else 2.6) / step.y)))
	var out := []
	var n := absi(id.hash())
	for row in rows:
		for col in cols:
			var k := n + row * 7 + col * 13
			var jitter := Vector2(float(k % 9) - 4.0, float((k / 9) % 5) - 2.0)
			var off := Vector2((float(col) - float(cols - 1) * 0.5 + (0.5 if row % 2 == 1 else 0.0)) * step.x,
				(float(row) - float(rows - 1) * 0.5) * step.y) + jitter
			if ring and (off / span).length() < 0.66:
				continue
			var cw := w * (0.72 + 0.56 * float(k % 5) / 4.0)
			var body := Rect2(p + off - Vector2(cw, cw * 0.4) * 0.5, Vector2(cw, cw * 0.4)).grow(-6.0)
			var on_ribbon := false  # every ribbon stays in sight: its own (blank, or named over a locked town) and its neighbours'
			for other in WorldLayout.ids():
				on_ribbon = on_ribbon or body.intersects(WorldLayout.ribbon(other).grow(2.0))
			if on_ribbon:
				continue
			out.append([k % 6, p + off, cw])
	return out


## The map's weather, in the vellum's own coordinates: roads and ways, the ships, sea glints, chimney smoke, a passing cloud, the dusk
## around the chosen town, and the cloud banks on what the god cannot reach.
func _draw_fx() -> void:
	_fx.draw_set_transform(-WorldLayout.LAND.position)
	var god := god_color()
	# Roads: inked as far as the god's reach goes.
	for id: String in WorldLayout.ROAD_PATHS:
		_draw_road(WorldLayout.ROAD_PATHS[id], road_part(id))
	# Ways not yet known: dots of ink from an open town toward a sealed one.
	for r: Dictionary in WorldLayout.ROUTES:
		if not Conquest.is_open(_slot, r.from):
			continue
		for n in range(6, 29):
			var u := float(n) / 32.0
			_fx.draw_circle(_route_point(r, u), 1.0, Color(INK.r, INK.g, INK.b, 0.75 * (1.0 - u * 0.4)))
	# The Capital's ships ride at anchor.
	for i in WorldLayout.SHIPS.size():
		var tex := piece("ship_%d" % i)
		if tex == null:
			continue
		var bob := sin(_t * 1.3 + float(i) * 1.9) if moving else 0.0
		var at: Vector2 = WorldLayout.SHIPS[i] + Vector2(0.0, bob * 0.7)
		var size := Vector2(22.0, 22.0 * float(tex.get_height()) / float(tex.get_width()))
		_fx.draw_set_transform(at - WorldLayout.LAND.position, deg_to_rad(bob * 2.2))
		_fx.draw_texture_rect(tex, Rect2(Vector2(-size.x * 0.5, -size.y + 2.0), size), false)
		_fx.draw_set_transform(-WorldLayout.LAND.position)
	# The sea glints.
	for i in _sparks.size():
		var a := pow(maxf(0.0, sin(_t * 1.1 + float(i) * 2.399)), 10.0) if moving else 0.0
		if a > 0.02:
			_fx.draw_rect(Rect2(_sparks[i], Vector2(1.5, 0.5)), Color(0.80, 0.90, 1.0, 0.75 * a))
	# Chimney smoke over a town that is not under cloud.
	for id in WorldLayout.ids():
		var s := WorldLayout.spot(id)
		if not s.has("smoke") or fog_of(id) > 0.05:
			continue
		for i in 5:
			var age := fposmod(_t * 0.10 + float(i) * 0.2, 1.0)
			var at: Vector2 = (s.smoke as Vector2) + Vector2(age * 7.0 + sin(age * 5.0 + float(i)) * 1.5, -age * 14.0)
			_fx.draw_circle(at, 1.1 + age * 2.8, Color(0.80, 0.78, 0.74, 0.34 * (1.0 - age)))
	# A cloud's shadow crossing the land.
	if moving:
		var cx := fposmod(_t * 7.0, 1100.0) - 220.0
		_stain(_fx, Vector2(cx, 150.0 + 40.0 * sin(_t * 0.05)), Vector2(300.0, 150.0), Color(0.02, 0.03, 0.08, 0.16))
	# Dusk on the map around the chosen town: the eye goes where the light is.
	if _hole == null:
		_hole = _disc(false, true)
	var sel: Vector2 = WorldLayout.spot(selected).get("place", Vector2(320.0, 180.0))
	var hole := Rect2(sel - WorldLayout.span(selected) * 4.2, WorldLayout.span(selected) * 8.4)
	var dusk := Color(0.02, 0.02, 0.06, 0.26)
	_fx.draw_texture_rect(_hole, hole, false, dusk)
	var land := WorldLayout.LAND
	_fx.draw_rect(Rect2(land.position.x, land.position.y, land.size.x, maxf(0.0, hole.position.y - land.position.y)), dusk)
	_fx.draw_rect(Rect2(land.position.x, hole.end.y, land.size.x, maxf(0.0, land.end.y - hole.end.y)), dusk)
	_fx.draw_rect(Rect2(land.position.x, hole.position.y, maxf(0.0, hole.position.x - land.position.x), hole.size.y), dusk)
	_fx.draw_rect(Rect2(hole.end.x, hole.position.y, maxf(0.0, land.end.x - hole.end.x), hole.size.y), dusk)
	# A town has just opened: the rest of the map holds its breath.
	if _scene > 0.0:
		_fx.draw_rect(WorldLayout.LAND, Color(0.02, 0.02, 0.06, 0.30 * minf(1.0, _scene)))
	# Cloud on what is locked or beyond reach: night under it, then the banks, drifting; a town that opens sheds them.
	for id in WorldLayout.ids():
		var f := fog_of(id)
		if f <= 0.0:
			continue
		var p: Vector2 = WorldLayout.spot(id).place
		var span: Vector2 = WorldLayout.span(id)
		var sealed := spot_state(id) == "sealed"
		_wash(_fx, p + Vector2(0.0, -2.0), span * 3.3, Color(0.035, 0.045, 0.10, (0.72 if sealed else 0.5) * f))
		if sealed:  # its blank ribbon is no brighter than its cloud
			var rib := WorldLayout.ribbon(id)
			_wash(_fx, rib.get_center(), rib.size * Vector2(1.7, 3.2), Color(0.05, 0.05, 0.10, 0.50))
		var stir := 2.6 if id == hovered else 1.0  # the mouse stirs the cloud
		var u := float(_reveal[id]) / REVEAL_SECONDS if _reveal.has(id) else 0.0
		var bank := cloud_bank(id, not sealed)
		for i in bank.size():
			var tex := piece("cloud_%d" % int(bank[i][0]))
			if tex == null:
				continue
			var ph := float(i) * 1.7 + float(id.hash() % 7)
			var drift := Vector2(sin(_t * 0.10 * stir + ph) * 5.0, cos(_t * 0.07 * stir + ph) * 1.5) * minf(stir, 1.6) if moving else Vector2.ZERO
			var at: Vector2 = (bank[i][1] as Vector2) + drift + ((bank[i][1] as Vector2) - p).normalized() * 60.0 * u
			var w: float = bank[i][2]
			var size := Vector2(w, w * float(tex.get_height()) / float(tex.get_width()))
			_fx.draw_texture_rect(tex, Rect2(at - size * 0.5, size), false, Color(0.88, 0.88, 0.94, (0.97 if sealed else 0.90) * (1.0 - u)))
		if _reveal.has(id):  # a ring of the god's light runs outward
			_fx.draw_arc(p, 8.0 + 70.0 * u, 0.0, TAU, 48, Color(god.r, god.g, god.b, 0.8 * (1.0 - u)), 2.0)


## Light, added to the painting: the candles in the frame's corner, the chosen town's pool, a conquered town's glow.
func _draw_glow() -> void:
	var flick := 0.0
	if moving:
		flick = 0.5 * sin(_t * 2.3) + 0.3 * sin(_t * 5.1 + 1.0) + 0.2 * sin(_t * 8.7)
	_stain(_glow, WorldLayout.CANDLES_AT, Vector2(150.0, 150.0), Color(1.0, 0.62, 0.22, 0.13 + 0.035 * flick))
	_stain(_glow, WorldLayout.CANDLES_AT + Vector2(0.0, -12.0), Vector2(44.0, 44.0), Color(1.0, 0.75, 0.35, 0.16 + 0.05 * flick))
	var god := god_color()
	for id in WorldLayout.ids():
		var p: Vector2 = WorldLayout.spot(id).place
		if Conquest.is_town(id) and Conquest.conquered(_slot, id) and not Conquest.besieged(_slot, id):
			_stain(_glow, p, WorldLayout.span(id) * 3.0, Color(god.r, god.g, god.b, 0.22))
		if crusade_state(id) == "besieged":  # a red light round the clashing swords
			var box := symbol_rect(id)
			var beat := 0.5 + 0.5 * sin(_t * TAU / SWORDS_LOOP) if moving else 0.5
			_stain(_glow, box.get_center(), box.size * 2.2, Color(0.95, 0.12, 0.06, 0.20 + 0.12 * beat))
		if id == selected:
			var pulse := 0.5 + 0.5 * sin(_t * 2.0) if moving else 0.5
			_stain(_glow, p, WorldLayout.span(id) * 3.4, Color(1.0, 0.80, 0.42, 0.20 + 0.07 * pulse))
		elif id == hovered and selectable(id):
			_stain(_glow, p, WorldLayout.span(id) * 3.0, Color(1.0, 0.80, 0.42, 0.13))


## The name ribbon drawn over a town's painted one: wide enough for `words` at the UI's size, centred where the painted ribbon is.
static func name_ribbon(id: String, words_width: float) -> Rect2:
	var c := WorldLayout.ribbon(id).get_center()
	var w := maxf(words_width + 12.0 + RIBBON_END * 2.0, 58.0)
	return Rect2(roundf(c.x - w * 0.5), roundf(c.y - RIBBON_H * 0.5 - 1.0), w, RIBBON_H)


## Draws the ribbon art in `rect`: its two folded ends at their own shape, its flat band stretched between them.
func _draw_ribbon(rect: Rect2, tint := Color.WHITE) -> void:
	var tex := piece("ribbon")
	if tex == null:
		return
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	var cut := tw * RIBBON_CUT
	_top.draw_texture_rect_region(tex, Rect2(rect.position, Vector2(RIBBON_END, rect.size.y)), Rect2(0.0, 0.0, cut, th), tint)
	_top.draw_texture_rect_region(tex, Rect2(rect.position.x + RIBBON_END, rect.position.y, rect.size.x - RIBBON_END * 2.0, rect.size.y), Rect2(cut, 0.0, tw - cut * 2.0, th), tint)
	_top.draw_texture_rect_region(tex, Rect2(rect.end.x - RIBBON_END, rect.position.y, RIBBON_END, rect.size.y), Rect2(tw - cut, 0.0, cut, th), tint)


## `s` cut to fit `room` at the small size, ".." where it was cut.
static func _clip(s: String, room: float) -> String:
	if UiTheme.width_in(s, UiTheme.SIZE_SMALL, room) <= room:
		return s
	var out := s
	while out.length() > 1 and UiTheme.width_in(out + "..", UiTheme.SIZE_SMALL, room) > room:
		out = out.substr(0, out.length() - 1)
	return out.strip_edges() + ".."


func _ink(at: Vector2, s: String, size: int, col := INK, face: Font = null, room := INF) -> void:
	_top.draw_string(face if face != null else UiTheme.font_for(size), at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, bold_px(size) if face != null else UiTheme.px_in(s, size, room), col)


static func _roman(n: int) -> String:
	return ["0", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"][clampi(n, 0, 10)]


func _draw_top() -> void:
	for id in WorldLayout.ids():
		_draw_spot(id)
	_ink(Vector2(roundf(WorldLayout.TITLE_AT.x - bold_width(TITLE, NAME_SIZE) * 0.5), WorldLayout.TITLE_AT.y), TITLE, NAME_SIZE, INK, bold())
	# Whose map this is: the god's tier and Faith on the frame, its emblem on the compass.
	var god := god_color()
	var tier := "TIER %s" % _roman(_slot.tier)
	var faith := "FAITH %d" % _slot.faith
	UiTheme.text(_top, Vector2(roundf(196.0 - UiTheme.width(tier, UiTheme.SIZE_SMALL)), 21.0), tier, UiTheme.SIZE_SMALL, UiTheme.COL_GOLD)
	UiTheme.text(_top, Vector2(444.0, 21.0), faith, UiTheme.SIZE_SMALL, UiTheme.COL_GOLD)
	# The god's jewel on the compass's boss.
	var c := WorldLayout.COMPASS_AT
	_top.draw_circle(c, 6.5, Color(0.07, 0.05, 0.08, 0.92))
	_top.draw_circle(c, 5.0, god.darkened(0.35))
	_top.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -4.5), c + Vector2(4.5, 0.0), c + Vector2(0.0, 4.5), c + Vector2(-4.5, 0.0)]), god)
	_top.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -4.5), c + Vector2(4.5, 0.0), c]), god.lightened(0.45))
	_top.draw_arc(c, 6.5, 0.0, TAU, 28, UiTheme.COL_GOLD_MID, 1.0)
	_draw_plate()
	_draw_back()
	if int(_visits.get(_slot.index, 0)) <= HINT_VISITS:
		var hint := FAN_HINT if fan_open else HINT
		var hint_x := roundf(320.0 - UiTheme.width(hint, UiTheme.SIZE_SMALL) * 0.5)
		UiTheme.text(_top, Vector2(hint_x, HINT_Y), hint, UiTheme.SIZE_SMALL, Color(UiTheme.COL_DIM.r, UiTheme.COL_DIM.g, UiTheme.COL_DIM.b, 0.8))
	if fan_open:
		_draw_fan()
	if line != "":
		var w := UiTheme.width(line, UiTheme.SIZE_SMALL) + 12.0
		var pill := Rect2(roundf(PLATE.get_center().x - w * 0.5), LINE_Y - 12.0, w, 16.0)
		_top.draw_rect(pill, Color(0.10, 0.04, 0.03, 0.90))
		UiTheme.text(_top, Vector2(pill.position.x + 6.0, LINE_Y), line, UiTheme.SIZE_SMALL, UiTheme.COL_BAD_TEXT)


## The card fan over the map: the dim sheet. The cards are views (TarotCardView) above it.
func _draw_fan() -> void:
	_top.draw_rect(Rect2(0.0, 0.0, 640.0, 360.0), Color(0.04, 0.02, 0.02, 0.62))


## A spot's writing: its name on a ribbon wide enough for it (a sealed spot keeps its painted ribbon, blank), the people's bar under
## it, the pointer over the chosen town, a conquered town's seal, and under a locked town a tag that says what opens it.
func _draw_spot(id: String) -> void:
	var state := spot_state(id)
	var god := god_color()
	var rib := WorldLayout.ribbon(id)
	var label := WorldLayout.name_of(id).to_upper()
	var size := NAME_SIZE
	if state != "sealed":
		rib = name_ribbon(id, bold_width(label, size))
	if id == selected or (id == hovered and selectable(id)):
		var chosen := id == selected
		var bob := sin(_t * 2.4) * 1.2 if moving and chosen else 0.0
		var ptr := piece("pointer")
		if ptr != null:
			var ptr_size := Vector2(10.0, 10.0 * float(ptr.get_height()) / float(ptr.get_width()))
			_top.draw_texture_rect(ptr, Rect2(Vector2(rib.get_center().x - ptr_size.x * 0.5, rib.position.y - ptr_size.y - 1.0 + bob), ptr_size), false,
				Color(1.0, 1.0, 1.0, 1.0 if chosen else 0.55))
	if state == "sealed":
		if id == hovered:
			_draw_tag(rib, SEALED_LINE)
		return
	var dim := state == "locked" and not _reveal.has(id)
	_draw_ribbon(rib, Color(0.72, 0.70, 0.74) if dim else Color.WHITE)
	var col := Color(INK.r, INK.g, INK.b, 0.7) if dim else INK
	_ink(Vector2(roundf(rib.get_center().x - bold_width(label, size) * 0.5), roundf(rib.position.y + rib.size.y * 0.5 + 2.5)), label, size, col, bold())
	if state == "locked":
		_draw_tag(rib, LOCK_LINE % [Conquest.UNLOCK_PERCENT, Conquest.town_name(Conquest.opener_of(id))])
		return
	if hunt_due(id):  # the Lantern hunts here tonight: a red mark on the ribbon's near end
		var at := Vector2(rib.position.x - 5.0, rib.get_center().y)
		_top.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 0), at + Vector2(0, 6), at + Vector2(-6, 0)]), Color(0.16, 0.03, 0.03))
		_top.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5), at + Vector2(5, 0), at + Vector2(0, 5), at + Vector2(-5, 0)]), UiTheme.COL_BAD)
		_top.draw_rect(Rect2(at + Vector2(-0.5, -3.0), Vector2(1.0, 3.5)), Color.WHITE)
		_top.draw_rect(Rect2(at + Vector2(-0.5, 1.5), Vector2(1.0, 1.0)), Color.WHITE)
	# The people's bar, under the ribbon.
	var bar := Rect2(roundf(rib.get_center().x - 15.0), rib.end.y + 3.0, 30.0, 3.0)
	_top.draw_rect(bar.grow(1.0), Color(0.12, 0.07, 0.04))
	_top.draw_rect(bar, Color(0.30, 0.20, 0.11))
	var part := float(Conquest.percent_of(_slot, id)) / 100.0
	_top.draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * part), bar.size.y)), god)
	if state == "besieged":
		_draw_banner(id, rib)
	var sym := battle_symbol(id)
	if sym.shown:
		_draw_swords(id, sym)
		_draw_glyphs(id, sym)
	if Conquest.conquered(_slot, id) and state != "besieged":  # the god's wax seal on the ribbon's end
		var at := Vector2(rib.end.x - 3.0, rib.get_center().y + 1.0)
		_top.draw_circle(at, 5.5, god.darkened(0.55))
		_top.draw_circle(at, 4.5, god.darkened(0.15))
		_top.draw_arc(at, 2.6, 0.0, TAU, 16, god.lightened(0.35), 1.0)


## The red banner hung over a besieged town's picture, under its name ribbon and people's bar: a swallow-tailed cloth with BESIEGED on it.
func _draw_banner(id: String, rib: Rect2) -> void:
	var g: Dictionary = _banners.get(id, {})
	if g.is_empty() or g.rib != rib:  # worked out once per ribbon, not every frame
		var w := maxf(UiTheme.width(BESIEGED, UiTheme.SIZE_SMALL) + 12.0, 52.0)
		var top := rib.end.y + 8.0
		var x := roundf(rib.get_center().x - w * 0.5)
		var h := 13.0
		g = {"rib": rib,
			"out": PackedVector2Array([Vector2(x - 1.0, top - 1.0), Vector2(x + w + 1.0, top - 1.0), Vector2(x + w + 1.0, top + h + 3.0),
				Vector2(x + w * 0.5, top + h - 2.0), Vector2(x - 1.0, top + h + 3.0)]),
			"cloth": PackedVector2Array([Vector2(x, top), Vector2(x + w, top), Vector2(x + w, top + h + 1.0), Vector2(x + w * 0.5, top + h - 3.0),
				Vector2(x, top + h + 1.0)]),
			"edge": Rect2(x, top, w, 1.0),
			"words": Vector2(roundf(x + w * 0.5 - UiTheme.width(BESIEGED, UiTheme.SIZE_SMALL) * 0.5), top + 10.0)}
		_banners[id] = g
	_top.draw_colored_polygon(g.out, BANNER_EDGE)
	_top.draw_colored_polygon(g.cloth, BANNER_CLOTH)
	_top.draw_rect(g.edge, BANNER_HEM)
	UiTheme.text(_top, g.words, BESIEGED, UiTheme.SIZE_SMALL, BANNER_WORDS)


## The crossed swords beside a town (CW33): a dark medallion, two blades with golden guards, and at the blow a spark. Warned: still, crossed, amber
## rim. At the gates: the loop of sword_pose(), red rim, the medallion's rim pulsing with it. A handful of polygons: cheap every frame.
func _draw_swords(id: String, sym: Dictionary) -> void:
	var c := symbol_rect(id).get_center()
	var k := SWORDS_BOX / 34.0  # the drawing is laid out on a 34-unit square
	var live: bool = sym.animated
	var pose := sword_pose(float(sym.phase) if moving else 0.52) if live else STILL_POSE
	var a: float = pose.angle
	var spark: float = pose.spark
	var rim := UiTheme.COL_BAD if live else Color(0.86, 0.66, 0.24)
	_top.draw_circle(c, 17.0 * k, Color(0.05, 0.02, 0.02, 0.96))
	_top.draw_circle(c, 15.5 * k, Color(0.26, 0.05, 0.05) if live else Color(0.22, 0.14, 0.06))
	if spark > 0.0:
		_top.draw_arc(c, 16.0 * k, 0.0, TAU, 40, rim, SWORDS_RIM_HIT)
	else:
		_top.draw_arc(c, 16.0 * k, 0.0, TAU, 40, rim, SWORDS_RIM)
	var meet := c + Vector2(0.0, 9.0 - 6.5 / tan(clampf(a, 0.3, 1.2))) * k
	if spark > 0.0:  # the flash lies behind the blades, so the crossing still reads through it
		var reach := (3.0 + 7.0 * spark) * k
		for n in 8:
			var ang := float(n) * TAU / 8.0 + 0.4
			_top.draw_line(meet, meet + Vector2(cos(ang), sin(ang)) * (reach if n % 2 == 0 else reach * 0.6), Color(1.0, 0.85, 0.40, 0.4 + 0.6 * spark), 2.0)
	for side in SWORD_SIDES:
		_draw_sword(c + Vector2(side * 6.5, 9.0) * k, Vector2(-side * sin(a), -cos(a)), k)
	if spark > 0.0:
		_top.draw_circle(meet, (1.0 + 1.5 * spark) * k, Color(1.0, 0.98, 0.80, 0.55 + 0.45 * spark))


## A small glyph under the swords for each tool the crusade brings (Crusade War 2, spec 6.6): a dark disc in the swords' rim colour and the tool drawn in
## polygons on the 18-unit square of its cell -- the siege tower, the catapult, the riders' lance and pennant. Procedural like the swords.
func _draw_glyphs(id: String, sym: Dictionary) -> void:
	var tools: PackedStringArray = sym.tools
	if tools.is_empty():
		return
	var cells := glyph_cells(id, tools.size())
	var rim := UiTheme.COL_BAD if bool(sym.animated) else Color(0.86, 0.66, 0.24)
	for i in tools.size():
		var cell := cells[i]
		var c := cell.get_center()
		_top.draw_circle(c, GLYPH * 0.5, Color(0.05, 0.02, 0.02, 0.96))
		_top.draw_circle(c, GLYPH * 0.5 - 1.0, Color(0.22, 0.14, 0.06))
		_top.draw_arc(c, GLYPH * 0.5 - 0.5, 0.0, TAU, 20, rim, 1.0)
		_draw_glyph(String(tools[i]), cell.position)


## One tool's picture, `at` the cell's top left (the cell is GLYPH = 18 units).
func _draw_glyph(tool: String, at: Vector2) -> void:
	var wood := Color(0.62, 0.42, 0.20)
	var dark := Color(0.06, 0.03, 0.03)
	var steel := Color(0.90, 0.93, 0.98)
	match tool:
		"tower":  # a tall wooden keep on wheels with a crenelled top and a bridge slanting down its front
			_top.draw_rect(Rect2(at + Vector2(5.0, 3.0), Vector2(8.0, 10.0)), dark)
			_top.draw_rect(Rect2(at + Vector2(6.0, 4.0), Vector2(6.0, 9.0)), wood)
			for x in [5.0, 8.0, 11.0]:
				_top.draw_rect(Rect2(at + Vector2(x, 2.0), Vector2(2.0, 2.0)), wood.lightened(0.15))
			_top.draw_rect(Rect2(at + Vector2(7.5, 7.0), Vector2(3.0, 4.0)), dark)
			_top.draw_line(at + Vector2(5.0, 5.0), at + Vector2(2.0, 11.0), dark, 2.0)
			_top.draw_circle(at + Vector2(6.5, 14.0), 1.8, dark)
			_top.draw_circle(at + Vector2(11.5, 14.0), 1.8, dark)
		"catapult":  # a frame, a wheel and the throwing arm cocked back with its stone in the sling
			_top.draw_line(at + Vector2(3.0, 13.0), at + Vector2(15.0, 13.0), dark, 3.0)
			_top.draw_line(at + Vector2(3.0, 13.0), at + Vector2(15.0, 13.0), wood, 1.0)
			_top.draw_line(at + Vector2(7.0, 13.0), at + Vector2(10.0, 8.0), wood, 2.0)
			_top.draw_line(at + Vector2(5.0, 12.0), at + Vector2(13.0, 3.5), dark, 3.0)
			_top.draw_line(at + Vector2(5.0, 12.0), at + Vector2(13.0, 3.5), wood.lightened(0.1), 1.0)
			_top.draw_circle(at + Vector2(13.5, 3.0), 2.0, Color(0.70, 0.70, 0.72))
			_top.draw_circle(at + Vector2(7.0, 14.0), 2.0, dark)
			_top.draw_circle(at + Vector2(7.0, 14.0), 0.8, wood)
		"riders":  # a lance with a red pennant over a galloping horse's back and head
			_top.draw_line(at + Vector2(2.0, 14.0), at + Vector2(15.0, 3.0), dark, 3.0)
			_top.draw_line(at + Vector2(2.0, 14.0), at + Vector2(15.0, 3.0), steel, 1.0)
			_top.draw_colored_polygon(PackedVector2Array([at + Vector2(12.0, 5.0), at + Vector2(8.0, 3.0), at + Vector2(9.0, 7.5)]), BANNER_CLOTH)
			_top.draw_colored_polygon(PackedVector2Array([at + Vector2(3.0, 12.0), at + Vector2(11.0, 10.0), at + Vector2(14.0, 8.0), at + Vector2(15.0, 10.0),
				at + Vector2(12.0, 12.0), at + Vector2(12.0, 15.0), at + Vector2(10.5, 15.0), at + Vector2(9.0, 13.0), at + Vector2(6.0, 13.5), at + Vector2(5.0, 15.5),
				at + Vector2(3.5, 15.0)]), wood.darkened(0.1))


## One blade from `hilt` along unit `dir`, `k` times the 34-unit drawing: grip, golden guard, a silver blade with a dark outline.
func _draw_sword(hilt: Vector2, dir: Vector2, k: float) -> void:
	var n := Vector2(-dir.y, dir.x)
	var guard := hilt + dir * 3.5 * k
	var tip := guard + dir * 21.0 * k
	var shoulder := guard + dir * 17.0 * k
	_top.draw_colored_polygon(PackedVector2Array([guard - n * 2.6 * k - dir, guard + n * 2.6 * k - dir, shoulder + n * 2.6 * k, tip + dir * 1.5, shoulder - n * 2.6 * k]),
		Color(0.04, 0.03, 0.04))
	_top.draw_colored_polygon(PackedVector2Array([guard - n * 1.6 * k, guard + n * 1.6 * k, shoulder + n * 1.6 * k, tip, shoulder - n * 1.6 * k]), Color(0.90, 0.93, 0.98))
	_top.draw_line(guard, tip - dir * 1.5, Color(0.56, 0.61, 0.70), 1.0)
	_top.draw_line(guard - n * 4.6 * k, guard + n * 4.6 * k, Color(0.04, 0.03, 0.04), 4.0)
	_top.draw_line(guard - n * 4.0 * k, guard + n * 4.0 * k, UiTheme.COL_GOLD, 2.0)
	_top.draw_line(hilt, guard, Color(0.36, 0.20, 0.10), 3.0)
	_top.draw_circle(hilt - dir * 0.5, 2.0 * k, UiTheme.COL_GOLD)


## A tag hanging under a ribbon, with a line in ink.
func _draw_tag(rib: Rect2, words: String) -> void:
	var tag := piece("tag")
	var tag_rect := Rect2(roundf(rib.get_center().x - 84.0), rib.end.y - 3.0, 168.0, 0.0)
	if tag != null:
		tag_rect.size.y = tag_rect.size.x * float(tag.get_height()) / float(tag.get_width())
		_top.draw_texture_rect(tag, tag_rect, false)
	_ink(Vector2(roundf(tag_rect.get_center().x - UiTheme.width(words, UiTheme.SIZE_SMALL) * 0.5), tag_rect.position.y + tag_rect.size.y * 0.80), words, UiTheme.SIZE_SMALL)


## The info card, pinned on the calm vellum: the chosen town in ink, and the Descend seal.
func _draw_plate() -> void:
	var plate := plate_rect(selected)
	var note := piece("note")
	if note != null:
		_top.draw_texture_rect(note, Rect2(plate.position + Vector2(1.5, 2.0), plate.size), false, Color(0.0, 0.0, 0.0, 0.35))
		_top.draw_texture_rect(note, plate, false)
	else:
		_top.draw_rect(plate, CARD)
		_top.draw_rect(plate, Color(0.36, 0.22, 0.10), false, 1.0)
	var lines := info_lines(selected)
	var left := plate.position.x + 18.0
	var room := descend_rect().position.x - left - 2.0
	var soft := Color(0.30, 0.18, 0.09)
	var head_y := plate_head_y(selected)
	_ink(Vector2(left, head_y), lines[0], HEAD_SIZE, INK, bold())
	var level_text := crusade_level_text(selected)
	if level_text != "":  # Halcyon's level, beside the name: the head row is above the seal, so it has the plate's width
		var after := left + bold_width(lines[0], HEAD_SIZE) + 8.0
		_ink(Vector2(after, head_y), _clip(level_text, plate.end.x - 12.0 - after), UiTheme.SIZE_SMALL, UiTheme.COL_BAD.darkened(0.25), null, plate.end.x - 12.0 - after)
	if lines.size() >= 3:  # an open town: its people on one line, then what waits there
		var people := "%s   %s" % [lines[1], lines[2]]
		_ink(Vector2(left, head_y + 11.5), _clip(people, room), UiTheme.SIZE_SMALL, soft, null, room)
	var crusade := crusade_plate_rows(selected)
	var rows := crusade if not crusade.is_empty() else plate_rows(selected)
	for k in (rows.size() if not crusade.is_empty() else mini(rows.size(), 2)):
		var row: Array = rows[k]
		var col := INK
		match String(row[1]):
			"red": col = UiTheme.COL_BAD.darkened(0.25)
			"soft": col = Color(soft.r, soft.g, soft.b, 0.85)
		var at := plate_row_at(selected, k)
		_ink(Vector2(left, float(at.y)), _clip(String(row[0]), float(at.room)), UiTheme.SIZE_SMALL, col, null, float(at.room))
	var lit := _can_descend() and drawn_in(selected) != ""
	var r := descend_rect()
	var seal := piece("seal" if lit else "seal_off")
	var seal_rect := Rect2(r.get_center().x - 19.0, r.get_center().y - 19.5, 38.0, 39.0)  # the arrow on the wax says Descend
	var down := _press > 0.0  # pressed: it sits on the card, no shadow
	if down:
		seal_rect.position += Vector2(0.5, 1.0)
	if seal != null:
		if not down:
			_top.draw_texture_rect(seal, Rect2(seal_rect.position + Vector2(1.0, 1.5), seal_rect.size), false, Color(0.0, 0.0, 0.0, 0.35))
		var shine := 1.18 if hovered_button == "descend" and lit and not down else 1.0
		_top.draw_texture_rect(seal, seal_rect, false, Color(shine, shine, shine))
	else:
		_top.draw_rect(seal_rect, WAX if lit else Color(0.42, 0.33, 0.24))


## The Back plate: brass, on the frame.
func _draw_back() -> void:
	var r := back_rect()
	var plate := piece("plate")
	var shine := 1.2 if hovered_button == "back" else 1.0
	if plate != null:
		_top.draw_texture_rect(plate, r.grow_individual(3.0, 2.0, 3.0, 2.0), false, Color(shine, shine, shine))
	else:
		_top.draw_rect(r, Color(0.36, 0.25, 0.09))
		_top.draw_rect(r, UiTheme.COL_GOLD_MID, false, 1.0)
	var label := "Back"
	UiTheme.text(_top, Vector2(roundf(r.get_center().x - UiTheme.width(label, UiTheme.SIZE_SMALL) * 0.5), r.position.y + 11.0), label, UiTheme.SIZE_SMALL, UiTheme.COL_TEXT)
