class_name Hud
extends Control
const BPFhud := preload("res://src/core/bench_prof.gd")
const BPX140 := preload("res://src/core/bench_prof.gd")
## The in-mission HUD (spec §5): the clock above, the objectives to the left, the city's state to the right,
## banners across the middle, Cael's lines (v0.10 M5, spec §5.2: what a Night 2 director has him say) on a plate of their
## own under them, and the slots below (v0.08: no Divine Power bar -- none is spent in a mission). A mission
## without a score (v0.08: The Warning) lists its objectives top left. It reads Rules, Crowd and the Citadel and
## changes nothing; it redraws only when what it shows has changed. v0.10 M6 adds the objective's
## clarity: the director's tags (a labelled diamond over each person or place worth finding, or an arrow at the screen's
## edge, kept to a frame; drawn first, under the HUD's own panels), the how-to-win plate under the objectives, and the
## intro tour's caption above the slots.

## How long one banner stays up.
const BANNER_SECONDS := 2.2
## The believer view (B): the gold of its marks and the aim's count, and how high its marks sit (under a mission's diamond).
const BELIEVER_COL := Color("ffd75a")
const BELIEVER_LIFT := 14.0
## The Veil's two refusals (Rules.cast(): BlightFx.refusal(), DreadOfTheDarkFx.refusal()) and their banners.
const VEIL_REFUSALS := {"no_blight": "NOTHING HERE TO BLIGHT", "no_dark": "NO DARK HERE TO DREAD"}
## Cael's lines (v0.10 M5, spec §5.2): how long one stays up (longer than a banner: it is a sentence to read), the top of
## its plate (just under the banner's bar, 116 to 144), and the gap between his name and the line.
const SUBTITLE_SECONDS := 4.0
const SUBTITLE_TOP := 148.0
const SUBTITLE_GAP := 6.0
## The banner's bar (y 116, 28 tall: its words are 22 u) and Cael's plate (17 tall) as _draw_banners() and _draw_subtitle() draw them.
const BANNER_TOP := 116.0
const BANNER_H := 28.0
const SUBTITLE_H := 17.0
## How far an edge arrow's disc reaches round its tip: a tip that close to the chain plate is moved off it (task 5 review I1).
const ARROW_PAD := 8.0
## A slot that refused a cast stays red for this long (spec §1; the buzz that goes with it is milestone 5's).
const FLASH_SECONDS := 0.35
## The clock turns red and pulses under this many seconds (spec §5).
const HURRY_AT := 30.0

const SLOT_SIZE := 42.0
const SLOT_GAP := 4.0
## A slot is a compact card (v0.08: six fit across the screen): the SLOT_SIZE icon on the left, and beside it the
## power's name over its cooldown. The card is SLOT_W wide at the most crowded (six make a 620-px row inside 640) and widens when the
## row has room (slot_w(), up to SLOT_W_MAX), so a name that cannot fit one line of 52 u fits whole. Its name takes up to two lines.
const SLOT_W := 100.0
const SLOT_W_MAX := 150.0
## The row keeps this far from the area's sides.
const SLOT_MARGIN := 20.0
## How wide the name may run beside the icon at the narrowest card, short of the card's right edge.
const NAME_ROOM := SLOT_W - SLOT_SIZE - 6.0
## A card's name takes at most this many lines.
const NAME_LINES := 2
## Where the slot row sits on a 640 x 360 screen: low, where the Divine Power bar was before v0.08. On a taller area the row keeps
## its distance from the bottom edge (slot_top()).
const SLOT_TOP := 316.0
const STABILITY_BAR := Vector2(96.0, 5.0)
## The objectives, top left: sized for four lines of TEXT_S text.
const OBJECTIVE_PANEL := Rect2(2.0, 2.0, 236.0, 60.0)
## The stability bar's legend: a short name for each part and its colour's index, in the bar's own order.
const LEGEND := [["Pop", 0], ["Infra", 1], ["Lead", 2], ["Mil", 3], ["Res", 4]]
## The dark plate under a slot's hotkey.
const PLATE_H := 12.0
## The mission info panel's button (I opens it too).
const INFO_KEY := "?"
## The Banishing Rite's bar under the clock (v0.05).
const RITE_BAR := Vector2(120.0, 4.0)
const RITE_TOP := 30.0
## The Lantern's rings on the clock (v0.11.2, spec 5.1): gold while it stirs, red while it burns.
const LANTERN_GOLD := Color("d8b23a")
const LANTERN_RED := Color("c8342a")
## The act's next timed events (v0.09), centred under the clock and the rite's bar: one line each.
const EVENTS_TOP := 44.0
## The strip's left edge keeps right of the how-to-win plate's widest reach (2 + HINT_W + 10) and a 4 px margin.
const LABEL_SLIDE := 48.0  ## how far an arrow's label may slide off the one before it (_slid_clear)
const EVENTS_LEFT_MIN := 252.0
## Halcyon's Gaze under the clock (v0.10), where the Banishing Rite's bar would sit (an Unaware town has no rite).
const GAZE_BAR := Vector2(120.0, 4.0)
const GAZE_TOP := 30.0
## A tag's diamond (v0.10's marks; M6's tags, MapTag): its half size unless the tag sets its own, and its dark edge (M5
## doubled it and gave it an edge, so it reads on the cobbles). Tags are drawn first, under the rest of the HUD, and their
## edge arrows right after them, also under the HUD's panels.
const MARK_R := 4.0
const MARK_EDGE := Color(0.04, 0.04, 0.06, 0.9)
## A tag's label (v0.10 M6) stands this far above its diamond; an edge arrow's label starts this far in from its tip, past
## the arrow's disc.
const LABEL_GAP := 2.0
const ARROW_REACH := 17.0
## The clock (22 u) and its Lantern ring: the ring's top and height, and the clock's baseline.
const CLOCK_BASE := 19.0
const CLOCK_PLATE_H := 20.0
## A mission without a score (v0.08: The Warning) lists its objectives top left instead, one row this tall each.
const ROW_H := 13.0
## How far in from the screen's sides the tags' arrows keep.
const EDGE_MARGIN := 10.0
## The tags' arrows keep to a frame (v0.10 M6): EDGE_MARGIN in from the screen's sides, below the clock, the Gaze bar and the
## events plate (TAG_TOP, clear of a two-row plate, which ends at 71, and of an up arrow's disc, 5 px above its tip) and just
## above the slot row, so a tag under any of them is pointed at, and no arrow is covered.
const TAG_TOP := 78.0
## The keepout's margin round the left HUD stack (v0.11 M6, mission spec §6.4): screen pixels beyond its right and bottom edges -- an
## arrow's disc (radius 10, centred 5 px behind its tip) on the border never reaches back behind a plate.
const STACK_PAD := 10.0
## How to win (v0.10 M6, spec §3): a line under the objectives, wrapped to HINT_W, at most HINT_LINES lines, pale gold.
const HINT_W := 236.0
const HINT_LINES := 3
const HINT_COL := Color("e8d690")
## The task line (MissionSteps): one short "do this now" plate under the how-to-win plate (or where it would be), drawn in both detail modes.
## TASK_PAD is the room to the left of its text for the gold marker.
const TASK_PAD := 9.0
## The tour's caption (v0.10 M6, spec §5): its plate's top, above the slot row (SLOT_TOP), and the word under it.
const CAPTION_TOP := 262.0
const SKIP_TEXT := "ANY KEY TO SKIP"
## The wishes (v0.11 M1, spec §5.2): a row each under the how-to-win plate, ROW_H tall, with an open box (WISH_BOX square), a
## tick once granted, or a cross and the words struck through once failed.
const WISH_BOX := 7.0
## A held keep wish's row ends with this word (Wish Rework §6.1).
const HELD_WORD := "HELD"
## The ASCEND plate (spec §6): centred above the slot row, clear of a focused power's modes; its word (22 u) and its key. 112 x 28 at the
## least; wider when the word and its key need it.
const ASCEND_SIZE := Vector2(112.0, 28.0)
const ASCEND_TOP := 268.0
const ASCEND_TEXT := "ASCEND"
const ASCEND_KEY := "F"
## The town prays (spec §5.1): the plate over the wishes heard during the night's first intro, its top and its title.
const PRAYERS_TOP := 176.0
const PRAYERS_TITLE := "THE TOWN PRAYS..."
## The Civilization Traits plate (Civilization Traits §6.2): at night start it shows each trait's name, gain and cost for TRAITS_PLATE_SECONDS
## (counted from play_began(), when the intro has landed), centred just above the ASCEND plate's row, TRAITS_WRAP wide at the most. TAB shows the
## same list all night in a column at the right, under the status plate, the gauge and the strip.
const TRAITS_PLATE_SECONDS := 8.0
const TRAITS_WRAP := 300.0
const TRAITS_PANEL_WRAP := 220.0
## v0.11.1 §1: the HUD collapses to one objective line, and TAB opens the rest (`details`). The how-to-win line flashes for HINT_FLASH
## seconds when play begins and whenever its (unfilled) words change; the cue on the objective row says what TAB does.
const HINT_FLASH := 8.0
const MORE_TEXT := "TAB more"
## The Crusade War's top-centre block (a director's war_bar(); no other mission has one): under the clock's plate (which ends at y 22), 160 wide so the left stack's
## plates (which end at x 240 on the narrowest screen) clear it. Row one is the spirit tug-of-war bar, row two the gate's pips and the two hosts' figures.
const WAR_BLOCK := Vector2(160.0, 33.0)
const WAR_TOP := 24.0
const WAR_BAR := Vector2(148.0, 12.0)
const WAR_PIP := 5.0
const WAR_PIP_GAP := 2.0
## The four step pips before the current step's words (collapsed): width of the four and their gap to the words.
const WAR_STEP_PIPS_W := 4.0 * 8.0 + 2.0
const LESS_TEXT := "TAB less"
## A scored mission's objective panel collapsed: no colour legend row, the Escaped line moved up to ESCAPED_Y_SHORT.
const OBJECTIVE_PANEL_SHORT := Rect2(2.0, 2.0, 236.0, 46.0)
const ESCAPED_Y := 54.0
const ESCAPED_Y_SHORT := 40.0
## v0.11.1 §3: an off-screen tag shows its label while the mouse is this close to its arrow's disc (or while `details` is on).
const ARROW_HOVER_PX := 12.0
## The ascent (spec §6): a pale gold column rising over the god's last cast spot for RISE_SECONDS of real time.
const RISE_SECONDS := 2.0
const RISE_COL := Color(1.0, 0.93, 0.7)
## How near a click must come to a waiting wish's tag to engage it (spec §5.2).
const ENGAGE_PX := 8.0
## The rite's win plate (god P3, MS §5, plan P3-18): centred, below the banner's bar (BANNER_TOP + BANNER_H) and Cael's line (SUBTITLE_TOP + SUBTITLE_H) so
## neither is covered while it shows (task 5 review I2), in place of the stack, the strip and the slots while it shows.
const RITE_PLATE_TOP := 168.0
const RITE_PLATE_H := 80.0
const RITE_PLATE_WRAP := 560.0

## The status line's margin from the area's right edge (top right).
const STATUS_MARGIN := 6.0

## Town Suspicion's gauge (spec 5.6): the bar (design units), the words it can say (the plate is as wide as the widest, so it does not shift
## as the word changes), and the room the badge of a Lantern night's clock needs right of its plate.
const SUSPICION_BAR := Vector2(48.0, 5.0)
const SUSPICION_WORDS := ["Calm", "Uneasy", "A GOD!", "Settling"]
const CLOCK_BADGE_ROOM := 34.0

## The viewport the world is drawn in (the mission's battlefield's). Hosted, the HUD lives in the root and the world in a SubViewport, so
## tag positions use this viewport's camera transform; null means the HUD's own viewport (not hosted, as before).
var world_viewport: Viewport
## Whether the believer view (B) is on: its gold marks are in all_tags().
var believer_view := false
var _rules: Rules
var _crowd: Crowd
var _town: Town
var _aim: Targeting
## Banners waiting their turn: [text, seconds shown, heard]. A banner rings ui_notice as it comes on screen, unless it
## came with a sound of its own.
var _banners: Array = []
## How many of the objective rows are the goal's own lines (the Crusade War wraps its goal to the room beside the war bar): what the collapsed panel keeps.
var _war_goal_n := 0
## The frame a slot last rang ui_ready on, so slots coming back on the same frame ring once.
var _ready_rang := -1
## The Divine Surge rings ui_surge, and Rules sends its banner straight after: that next banner stays quiet.
var _quiet_next_banner := false
## Cael's lines waiting their turn (v0.10 M5): [text, seconds shown].
var _subtitles: Array = []
## Seconds of red left per slot, for the refused-cast flash.
var _flash := PackedFloat32Array()
## The god's ability bar of a Might night (setup() makes it when the Rules carry a pool); null on every other night, where the slot row is drawn.
var bar: AbilityBar = null
## The god type the bar's own page is (Mission sets it from the def before setup()).
var bar_type := ""
## What the last frame drew, so an unchanged HUD costs nothing.
var _drawn := ""
## The slot icons, taken once. PowerBook.hud_icon() goes through load(), and a texture asked for during
## _draw() can reach the draw list before the GPU has it -- which paints a solid white block, and because the
## HUD only redraws when something changes, the block stays white for the rest of the mission.
var _slot_icons: Array[Texture2D] = []
## The 84 px painted icons, taken with them: the one drawn is the one UiIcon.texture_for() picks for the scale (even multiples use these).
var _slot_icons_big: Array[Texture2D] = []
## The powers' whole names, taken once with their icons; slot_name_lines() breaks them to the card's width.
var _slot_names: Array[String] = []
## slot_name_lines() by name and room.
var _name_lines := {}
## The tags' layout for the frame being drawn (v0.10 M6, tag_layout()): placed by _draw_tags() and shared with
## _draw_tag_arrows(), so the arrows' labels keep clear of the map's.
var _layout: Array = []
## The tour's caption on screen (v0.10 M6); "" for none.
var _caption := ""
## The tags' own layer (board tags): a child drawn behind the HUD, so the tags under its panels can follow the camera
## every frame while the rest of the HUD stays a still picture (a whole-HUD redraw a frame cost Last Judgement, which
## always tags its Citadel, ~0.7 ms). It redraws only when what it shows has changed (_tag_signature()).
var _tag_layer: Control
var _tags_drawn := []
## The pause menu is up over this HUD (set_pause_hidden): the map's tags and Cael's plate stay out of sight, so no word of theirs shows through or beside the menu's buttons.
var _pause_hidden := false
## What the drawing helpers draw on: the HUD, or the tag layer while it draws (_draw_tag_layer()).
var _canvas: CanvasItem = self
## The night's first intro is up (v0.11 M1): Mission sets it, and the prayers plate shows the wishes heard.
var praying := false
## The intro is up (v0.11.1, spec §2): Mission sets it. The HUD then draws the clock, the slots and one message (a banner, a
## tour caption or the prayers plate): the objective stack, the strip, the status line and the Gaze bar wait for play.
var intro := false
## The ascent's column (v0.11 M1): its ground point (Vector2.INF for none) and its real seconds so far.
var _rise_at := Vector2.INF
var _rise_age := 0.0
## The why-not banners' rate limit (Mission clarity, spec 6.1) and the real seconds it counts on (advance() keeps it, as _rise_age is kept).
var _why := WhyNotGate.new()
var _why_clock := 0.0
## How wide the column is drawn, 1.0 for the ascent's (god P3, MS §5: a won rite's rises larger, Mission.RITE_RISE).
var _rise_scale := 1.0
## The rite's win plate lines (MS §5) while it shows; empty otherwise.
var _rite_lines := PackedStringArray()
## The objective rows, the how-to-win line and its wrapped lines, taken once at the start of advance() and dropped at its end (v0.11
## M6's final review): the redraw signature and the tags' keepout (stack_rect(), each frame) read them several times a frame, and the
## line's wrapping was done twice for each. null outside advance(), where every reader takes them live.
var _frame_rows: Variant = null
var _frame_hint: Variant = null
var _frame_lines: Variant = null
## The task line (MissionSteps) taken once per advance() as well.
var _frame_task: Variant = null
## The last why-not banner pushed (Mission Info Panel), "" once the task step changes.
var last_why_not := ""
## How many why-not banners have shown this night (the tutorial's first_why_not edge).
var why_count := 0
var _why_step := ""
## The wish rows taken once per advance() as well (v0.11.1 fix round): the signature and the keepout read them several times a frame.
var _frame_wishes: Variant = null
## The events strip's rect on this screen, taken once by fixed_plates(): the stack's plates each ask for it. null elsewhere.
var _frame_events: Variant = null
## The cue's plate width by its text (two texts): measured once.
var _cue_widths := {}
## v0.11.1: expanded (TAB) or collapsed. Static, so it holds for the session across missions, restarts and acts (spec §1.3); nothing but
## the HUD reads it.
static var details := false
## The how-to-win flash: the unfilled line last seen, the seconds of flash left, and whether play has begun (play_began()).
var _hint_key := ""
var _hint_left := 0.0
## Seconds left on the night's traits plate (play_began() sets it to TRAITS_PLATE_SECONDS).
var _traits_left := 0.0
var _played := false


## Back to a fresh session (v0.11.1): collapsed. The suite calls it before each test file, so no file depends on what ran before it in
## the same process.
static func reset_session() -> void:
	details = false


func setup(rules: Rules, crowd: Crowd, town: Town, aim: Targeting) -> Hud:
	_rules = rules
	_crowd = crowd
	_town = town
	_aim = aim
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE  # the player is aiming at the town, not clicking the HUD
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # icons are drawn at native multiples: no smoothing between their pixels
	_flash.resize(_rules.loadout.size())
	_flash.fill(0.0)
	_slot_icons.clear()
	_slot_icons_big.clear()
	for i in _rules.loadout.size():
		_slot_icons.append(PowerBook.hud_icon(_rules.key(i)))
		_slot_icons_big.append(PowerBook.icon(_rules.key(i)))
	_slot_names.clear()
	_name_lines.clear()
	for i in _rules.loadout.size():
		_slot_names.append(String(_rules.power(i).get("name", "")))
	if _rules.might != null:
		bar = AbilityBar.new().setup(_rules, bar_type)
	_rules.banner.connect(push_banner)
	_rules.quiet_banner.connect(func(text: String) -> void: push_banner(text, true))
	_rules.subtitle.connect(push_subtitle)
	# After the director's own handler (it connected in its own set-up), so a cast that turned a target is judged on what it did.
	_rules.cast_made.connect(_on_cast_why)
	_rules.cast_refused.connect(_on_cast_refused)
	_rules.recharged.connect(_on_recharged)
	_rules.surged.connect(_on_surged)
	if _tag_layer == null:
		_tag_layer = Control.new()
		_tag_layer.name = "Tags"
		_tag_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tag_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tag_layer.show_behind_parent = true  # under every panel of the HUD, as the tags were drawn first
		_tag_layer.draw.connect(_draw_tag_layer)
		add_child(_tag_layer)
	if not resized.is_connected(_relayout):
		resized.connect(_relayout)
	return self


func _enter_tree() -> void:
	if not UiScale.notifier.changed.is_connected(_on_scale):
		UiScale.notifier.changed.connect(_on_scale)


func _exit_tree() -> void:
	if UiScale.notifier.changed.is_connected(_on_scale):
		UiScale.notifier.changed.disconnect(_on_scale)


## The window or the scale changed (UiScale.apply): everything is laid out again.
func _on_scale(_lay: Dictionary) -> void:
	_relayout()


func _relayout() -> void:
	_drawn = ""
	_tags_drawn = []
	_name_lines.clear()
	queue_redraw()


func _process(delta: float) -> void:
	var t__ := BPX140.begin()
	_process__raw(delta)
	BPX140.add(&"p:hud", t__)


func _process__raw(delta: float) -> void:
	advance(delta)


## Age the banners and Cael's lines, and redraw when anything on screen has changed. v0.11 M6's final review: the objective rows and
## the how-to-win line are taken once for the whole advance (_frame_rows, _frame_hint, _frame_lines).
func advance(delta: float) -> void:
	if bar != null:
		bar.advance(delta)
	if _rules != null and _rules.mission != null:
		_frame_rows = objective_rows()
		_frame_wishes = _build_wish_rows()
		_frame_hint = hint_text()
		_frame_task = task_text()
		# The why-not lives while the step does: the step is its label and place, not the line, whose counter ticks (final review I1).
		var cur := MissionSteps.current(_rules)
		var step_id := "%s|%s" % [cur.get("t", ""), cur.get("index", -1)]
		if step_id != _why_step:
			_why_step = step_id
			last_why_not = ""
		_step_hint_flash(delta)
		_frame_lines = hint_lines(String(_frame_hint)) if hint_shown() else PackedStringArray()
	_advance(delta)
	_frame_rows = null
	_frame_wishes = null
	_frame_hint = null
	_frame_lines = null
	_frame_task = null


## advance()'s work, with the frame's rows and line taken (v0.11 M6's final review).
func _advance(delta: float) -> void:
	_why_clock += delta / maxf(Engine.time_scale, 0.001)
	_age(_banners, delta, BANNER_SECONDS)
	_age(_subtitles, delta, SUBTITLE_SECONDS)
	if _rise_at != Vector2.INF:
		_rise_age += delta / maxf(Engine.time_scale, 0.001)  # real seconds, through the ascent's slow motion
	if not _banners.is_empty() and not bool(_banners[0][2]):
		_banners[0][2] = true
		UiSound.play(&"ui_notice")
	var flashing := false
	for i in _flash.size():
		_flash[i] = maxf(0.0, _flash[i] - delta)
		flashing = flashing or _flash[i] > 0.0
	# The tags follow their people and the camera (v0.10 M6): their own layer redraws whenever a tag or the camera has
	# changed, and once more as the last goes (board tags).
	var tags_now := _tag_signature()
	if tags_now != _tags_drawn and _tag_layer != null:
		_tags_drawn = tags_now
		_tag_layer.queue_redraw()
	# Banners and Cael's lines fade, a refused slot burns red and the last half minute pulses: while any of those is on
	# screen the HUD is an animation and redraws every frame. The rest of the time it is a still picture.
	if flashing or not _banners.is_empty() or not _subtitles.is_empty() or _rules.time_left <= HURRY_AT or rising():
		_drawn = ""
		queue_redraw()
		return
	var now := _signature()
	if now != _drawn:
		_drawn = now
		queue_redraw()


## Ages the one on screen of a queue of [text, seconds shown] and lets go of those whose time is up. Only the one on screen
## (index 0, the only one drawn) ages: one waiting behind it must not lose part of its own showing to the time it spent
## queued.
static func _age(queue: Array, delta: float, seconds: float) -> void:
	if not queue.is_empty():
		queue[0][1] += delta
	while not queue.is_empty() and float(queue[0][1]) >= seconds:
		queue.pop_front()


## "Destroy the Royal Citadel - 60% left", the spec's objective line.
func objective_text() -> String:
	var left := 0.0
	if is_instance_valid(_town) and is_instance_valid(_town.citadel):
		left = _town.citadel.fraction()
	return "Destroy the Royal Citadel - %d%% left" % roundi(left * 100.0)


## The objective panel of a mission without a score (v0.08), as [text, mark] rows: each primary objective with a line
## to show (mark ""), then each bonus -- "ok" while it holds, "x" once it has failed.
func objective_rows() -> Array:
	var t__ := BPFhud.begin()
	var r__: Array = objective_rows__hud()
	BPFhud.add(&"f:hud.objective_rows", t__)
	BPFhud.count(&"nf:hud.objective_rows")
	return r__


func objective_rows__hud() -> Array:
	var rows := []
	var war := not _war().is_empty()
	var room := _war_room() if war else 0.0
	_war_goal_n = 0
	for o in _rules.objectives:
		var s := o.hud_text(_rules)
		if s != "":
			if war:
				for line in UiTheme.wrap(s, room, UiTheme.TEXT_S):  # the goal wraps to the room beside the war bar, one row a line
					rows.append([line, ""])
					_war_goal_n += 1
			else:
				rows.append([s, ""])
	if _rules.director != null:
		var marks := _rules.director.row_marks()
		for line in _rules.director.hud_rows():  # a director's own lines (the Cube's, the Crusade's steps); none for every other mission
			rows.append([line, String(marks.get(line, "")), bar_fraction(line)])
	for b in _rules.bonuses:
		rows.append([b.hud_text(_rules), "x" if b.check(_rules) == Objective.Status.FAILED else "ok"])
	return rows


## The share (0..1) a director's line "NAME n%" fills as a bar behind its text, -1 for a line that is no such growth.
static func bar_fraction(text: String) -> float:
	if not text.ends_with("%"):
		return -1.0
	var at := text.rfind(" ")
	var num := text.substr(at + 1, text.length() - at - 2)
	return clampf(float(num) / 100.0, 0.0, 1.0) if at > 0 and num.is_valid_int() else -1.0


## The objective rows this advance took (v0.11 M6's final review), else live.
func _rows_now() -> Array:
	return _frame_rows if _frame_rows != null else objective_rows()


## The how-to-win line this advance took (v0.11 M6's final review), else live.
func _hint_now() -> String:
	return String(_frame_hint) if _frame_hint != null else hint_text()


## The how-to-win line's wrapped lines this advance took (v0.11 M6's final review), else wrapped live.
func _lines_now() -> PackedStringArray:
	if _frame_lines != null:
		return _frame_lines
	return hint_lines(hint_text()) if hint_shown() else PackedStringArray()


## The task line's words for the night as it stands (MissionSteps), "" for none.
func task_text() -> String:
	if _rules == null or _rules.mission == null:
		return ""
	return MissionSteps.line(_rules)


## The task line this advance took, else live.
func _task_now() -> String:
	return String(_frame_task) if _frame_task != null else task_text()


## TAB (v0.11.1 §1.2): everything, or the short screen again.
func toggle_details() -> void:
	details = not details


## The cue's plate width: measured once per text.
func _cue_width() -> float:
	var text := cue_text()
	if not _cue_widths.has(text):
		_cue_widths[text] = plate_size(text).x
	return _cue_widths[text]


## The cue on the objective row: what TAB does now.
func cue_text() -> String:
	return LESS_TEXT if details else MORE_TEXT


## Play begins (v0.11.1 §1.1): the intro has landed (or a scripted run starts), so the how-to-win line flashes once, and from now on a
## change of its words flashes it again.
func play_began() -> void:
	_played = true
	_hint_key = hint_key()
	_hint_left = HINT_FLASH if _hint_key != "" else 0.0
	_traits_left = TRAITS_PLATE_SECONDS if not _trait_list().is_empty() else 0.0


## Ages the flash and restarts it when the unfilled words have changed (after play_began() only). A ticking `{n}` does not change them.
func _step_hint_flash(delta: float) -> void:
	_hint_left = maxf(0.0, _hint_left - delta)
	_traits_left = maxf(0.0, _traits_left - delta)
	if not _played:
		return
	var key := hint_key()
	if key != _hint_key:
		_hint_key = key
		_hint_left = HINT_FLASH if key != "" else 0.0


## The how-to-win plate is up: expanded, or flashing; and there is a line.
func hint_shown() -> bool:
	return (details or _hint_left > 0.0) and _hint_now() != ""


## The objective rows as drawn: collapsed, the main one only.
func rows_shown() -> Array:
	var rows := _rows_now()
	if details or rows.size() <= 1:
		return rows
	if not _war().is_empty():
		# The Crusade War collapsed: the goal's lines and the one step in hand (the four pips before it say how far the rest are); TAB lists all four.
		var picked := rows.slice(0, _war_goal_n)
		for r: Array in rows.slice(_war_goal_n):
			if r.size() > 2 and String(r[1]) != "ok":
				picked.append(r)
				break
		return picked
	var kept := [rows[0]]
	for r: Array in rows.slice(1):
		if r.size() > 2:
			kept.append(r)  # a director's own line (the Cube's HUD lines) always shows
	return kept


## The objective panel of a scored mission as drawn.
func objective_panel() -> Rect2:
	return OBJECTIVE_PANEL if details else OBJECTIVE_PANEL_SHORT


## The act's next two timed events (v0.09) as [clock, label] rows, e.g. ["0:23", "The bonfire lights"]; empty for a
## mission whose director keeps no timeline.
func event_rows() -> Array:
	var rows := []
	var want := 2 if details else 1
	# v0.11.2 (spec 5.2): the Lantern's rows (the Bearer sets out, reaches the tower; a Herald reaches the Temple) merge with the timeline's by the
	# seconds still to come, soonest first; collapsed, the soonest of all.
	var soon: Array[Dictionary] = []
	if _rules.director != null and _rules.director.timeline != null:
		soon.append_array(_rules.director.timeline.upcoming(want))
	if _rules.lantern != null:
		soon.append_array(_rules.lantern.strip_rows())
	if _rules.director != null:
		soon.append_array(_rules.director.strip_rows())  # god P3 (MS §3.4): a rite's clergy march counts down here; empty for every other director
	soon.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["in"]) < float(b["in"]))
	for e: Dictionary in soon.slice(0, want):
		rows.append([String(e["clock"]) if e.has("clock") else UiTheme.clock(float(e["in"])), String(e["label"])])  # (a row may carry no countdown)
	return rows


## The how-to-win line for the mission or act being played, in its director's phase (v0.10 M6, MissionHints); once a board
## night's main objective is done (v0.11 M1, spec §6), the open wishes' or the ascent's; "" for none. v0.11 M4: a line that counts
## down shows the director's seconds (MissionHints.filled()).
func hint_text() -> String:
	if _rules == null or _rules.mission == null:
		return ""
	if _rules.main_done or _rules.director == null:
		return hint_key()
	return MissionHints.filled(hint_key(), _rules.director.hint_seconds())


## The how-to-win line with its seconds unfilled (v0.11.1): what the flash keys on, so a ticking `{n}` never re-flashes it.
func hint_key() -> String:
	if _rules == null or _rules.mission == null:
		return ""
	# v0.11.2 (spec 5.3, final-review ruling C17): a Herald running first (the instant loss the Lantern owns); then the director's own phase line
	# when it has one (a collector running for the Citadel, a report running to the Temple: they are instant losses too); then the Lantern's
	# counterplay lines; "" gives the rest back. The clock ring shows the Lantern's state whatever the plate says.
	if _rules.lantern != null:
		var phase := _rules.lantern.hint_phase()
		var lantern_line := MissionHints.lantern_line(phase)
		if lantern_line != "" and not (phase == "herald" or phase == "herald_silent") and _director_line_up():
			lantern_line = ""
		if lantern_line != "":
			return lantern_line
	if _rules.main_done:
		return MissionHints.wishes_line(first_how()) if _open_wishes() else MissionHints.ASCEND_LINE
	if _rules.director == null:
		return MissionHints.line(_rules.mission.id)
	return MissionHints.line(_rules.mission.id, _rules.director.hint_phase(), _rules.mission.tier_floor >= 0)


## The mission's director is in a phase with a line of its own (not its default one), and the night's main objective is not done (C17).
func _director_line_up() -> bool:
	if _rules.main_done or _rules.director == null:
		return false
	var phase := _rules.director.hint_phase()
	return phase != "" and MissionHints.has_line(_rules.mission.id, phase)


## A wish of the night is still open (v0.11 M1).
func _open_wishes() -> bool:
	if _rules.descent == null:
		return false
	for w in _rules.descent.wishes:
		if w.status == Objective.Status.PENDING:
			return true
	return false


## The how-to-win line as drawn (v0.10 M6): wrapped to HINT_W, at most HINT_LINES lines; none for no line.
static func hint_lines(text: String) -> PackedStringArray:
	if text == "":
		return PackedStringArray()
	return UiTheme.wrap(text, HINT_W, UiTheme.TEXT_S).slice(0, HINT_LINES)


## How wide the how-to-win plate is as drawn (v0.10 M6): its widest line plus the plate's padding; 0 for no lines.
static func hint_width(lines: PackedStringArray) -> float:
	if lines.is_empty():
		return 0.0
	var wide := 0.0
	for l in lines:
		wide = maxf(wide, UiTheme.width(l, UiTheme.TEXT_S))
	return wide + 10.0


## The events plate's rectangle on a screen `w` wide (v0.10 M6; factored out of _draw_events() so the how-to-win plate can
## keep clear of it): centred under the clock, `Rect2()` when it has no rows.
func events_rect(w: float) -> Rect2:
	var t__ := BPFhud.begin()
	var r__: Rect2 = events_rect__hud(w)
	BPFhud.add(&"f:hud.events_rect", t__)
	BPFhud.count(&"nf:hud.events_rect")
	return r__


func events_rect__hud(w: float) -> Rect2:
	if _frame_events != null and w == _view().x:
		return _frame_events
	var rows := event_rows()
	if rows.is_empty() or rite_plate_up():
		return Rect2()
	var wide := 0.0
	for row: Array in rows:
		wide = maxf(wide, UiTheme.width(String(row[0]) + "  " + String(row[1]), UiTheme.TEXT_S))
	# The plate starts 4 px above EVENTS_TOP, just under the rite's plate (which ends at 39 while it chants). It is centred under the clock, but never
	# starts left of EVENTS_LEFT_MIN: with the wider spaces the how-to-win plate (HINT_W wide) would otherwise run into a wide strip and be pushed below it,
	# deepening the left stack.
	var left := maxf(roundf((w - wide) * 0.5) - 4.0, minf(EVENTS_LEFT_MIN, w - wide - 8.0))
	var top := EVENTS_TOP - 4.0
	var war := war_block(w)
	if war.has_area():
		top = maxf(top, war.end.y + 2.0)  # the Crusade War's block takes the strip's place under the clock; the strip sits just under it
	return Rect2(left, top, wide + 8.0, 5.0 + ROW_H * float(rows.size()))


## Where the how-to-win plate starts (v0.10 M6): under the objective panel of a scored mission, else under the objective
## rows (at the top with none) -- and, when that would run it into the events plate (the events plate's left edge short
## of this plate's right edge, the two sharing some height, a 4 px margin counted), 4 px below the events plate instead.
## Read only, from the same data _draw() uses.
func hint_top() -> float:
	var top := objective_panel().end.y + 4.0
	if not _rules.mission.scored:
		var rows := rows_shown().size()
		top = 2.0 + (5.0 + ROW_H * float(rows) + 4.0 if rows > 0 else 0.0)
	var lines := _lines_now()
	var events := events_rect(_view().x)
	if lines.is_empty() or events.size == Vector2.ZERO:
		return top
	var high := top + 5.0 + UiTheme.LINE_S * float(lines.size())
	if events.position.x < 2.0 + hint_width(lines) and top - 4.0 < events.end.y and high + 4.0 > events.position.y:
		return events.end.y + 4.0
	return top


## Where the how-to-win plate is drawn (v0.10 M6); `Rect2()` for no line.
func hint_rect() -> Rect2:
	var lines := _lines_now()
	if lines.is_empty():
		return Rect2()
	return Rect2(2.0, hint_top(), hint_width(lines), 5.0 + UiTheme.LINE_S * float(lines.size()))


## The task line's plate as drawn: under the how-to-win plate when that shows, else where it would start (under the objectives), and clear of the
## events plate as the how-to-win plate is. Rect2() for no line.
func task_rect() -> Rect2:
	return _task_plate(hint_rect())


## task_rect() under a how-to-win plate `hint` already measured (stack_rect() and the wishes' plate share it).
func _task_plate(hint: Rect2) -> Rect2:
	var text := _task_now()
	if text == "":
		return Rect2()
	var size := Vector2(TASK_PAD + UiTheme.width(text, UiTheme.TEXT_S) + 6.0, 5.0 + UiTheme.LINE_S)
	var top := hint.end.y + 4.0 if hint.size != Vector2.ZERO else hint_top()
	var events := events_rect(_view().x)
	if events.size != Vector2.ZERO and events.position.x < 2.0 + size.x and top - 4.0 < events.end.y and top + size.y + 4.0 > events.position.y:
		top = events.end.y + 4.0
	return Rect2(2.0, top, size.x, size.y)


## The objective plate as drawn (v0.11 M6, factored out of _draw_rows() so the keepout reads the same rectangle): a scored mission's
## OBJECTIVE_PANEL, else the rows' plate, Rect2() with no rows.
func objective_rect() -> Rect2:
	if _rules.mission.scored:
		return objective_panel()
	var rows := rows_shown()
	if rows.is_empty():
		return Rect2()
	var wide := 0.0
	var first_w := -1.0
	for row: Array in rows:
		var row_w := UiTheme.width(String(row[0]), UiTheme.TEXT_S) + (12.0 if String(row[1]) != "" else 0.0) + _row_pad(row)
		if first_w < 0.0:
			first_w = row_w
		wide = maxf(wide, row_w)
	# The cue sits at the right end of the first row (v0.11.1): the plate is at least as wide as that row and the cue side by side.
	wide = maxf(wide, first_w + _cue_width() + 4.0)
	return Rect2(2.0, 2.0, wide + 10.0, 5.0 + ROW_H * float(rows.size()))


## The cue's plate as drawn (v0.11.1 §1.1): at the right end of the objective row; a scored panel's, at the right end of its Escaped line.
## Rect2() with nothing to put it on.
func cue_rect() -> Rect2:
	if _rules == null or _rules.mission == null:
		return Rect2()
	var box := Vector2(_cue_width(), PLATE_H)
	if _rules.mission.scored:
		var panel := objective_panel()
		return Rect2(panel.end.x - 3.0 - box.x, (ESCAPED_Y if details else ESCAPED_Y_SHORT) - (PLATE_H - 3.0), box.x, box.y)
	var plate := objective_rect()
	if not plate.has_area():
		return Rect2()
	return Rect2(plate.end.x - 3.0 - box.x, 14.0 - (PLATE_H - 3.0), box.x, box.y)


## The director's war bar (Crusade War), {} for every other mission.
func _war() -> Dictionary:
	return _rules.director.war_bar() if _rules != null and _rules.director != null else {}


## The war block's rectangle on a screen `w` wide (centred under the clock), Rect2() for a mission without one.
func war_block(w: float) -> Rect2:
	if _war().is_empty():
		return Rect2()
	return Rect2(roundf((w - WAR_BLOCK.x) * 0.5), WAR_TOP, WAR_BLOCK.x, WAR_BLOCK.y)


## The room a goal line has beside the war block: the objective plate (plus the "?" button's reach) ends 4 units left of the block -- and, with TAB
## open (the plate is then tall enough to reach the wave strip's rows), left of where the strip can start -- and the first row shares its plate
## with the TAB cue.
func _war_room() -> float:
	var reach := 4.0 + plate_size(INFO_KEY).x + 4.0
	var edge := war_block(_view().x).position.x
	if details:
		edge = minf(edge, EVENTS_LEFT_MIN)
	return edge - 4.0 - reach - 2.0 - 10.0 - _cue_width() - 4.0


## The extra width a row takes: the step row's four pips (the Crusade War collapsed).
func _row_pad(row: Array) -> float:
	return WAR_STEP_PIPS_W if row.size() > 2 and not details and not _war().is_empty() else 0.0


## The "?" button (Mission Info Panel): a small plate right of the TAB cue, Rect2() while the play plates are not up. A click opens the panel.
func info_button_rect() -> Rect2:
	if _rules == null or _rules.mission == null or intro or rite_plate_up():
		return Rect2()
	var cue := cue_rect()
	if not cue.has_area():
		return Rect2()
	var box := plate_size(INFO_KEY)
	return Rect2(cue.end.x + 4.0, cue.position.y, box.x + 4.0, box.y)


## The wishes' plate as drawn (v0.11 M6, factored out of _draw_wishes()): Rect2() with no rows.
func wishes_rect() -> Rect2:
	return _wishes_plate(hint_rect())


## The wishes' plate under a how-to-win plate `hint` already measured (v0.11 M6): stack_rect() measures the hint once and shares it.
func _wishes_plate(hint: Rect2) -> Rect2:
	var rows := wish_rows_shown()
	if rows.is_empty():
		return Rect2()
	var wide := 0.0
	for row: Array in rows:
		wide = maxf(wide, UiTheme.width(String(row[0]), UiTheme.TEXT_S))
	return Rect2(2.0, _wishes_top_under(hint), wide + 22.0, 5.0 + ROW_H * float(rows.size()))


## The left HUD stack as drawn this frame (v0.11 M6, mission spec §6.4): from the screen's corner to the right edge of the widest of the
## objective plate, the hint plate and the wishes' plate, and down to the bottom of the lowest, STACK_PAD beyond both. The plates are
## drawn whenever the HUD is -- the tour's caption and the night's end leave them -- so it is empty only while none has anything to show.
## The tags' keepout (_draw_tags()).
func stack_rect() -> Rect2:
	var t__ := BPFhud.begin()
	var r__: Rect2 = stack_rect__hud()
	BPFhud.add(&"f:hud.stack_rect", t__)
	BPFhud.count(&"nf:hud.stack_rect")
	return r__


func stack_rect__hud() -> Rect2:
	if _rules == null or _rules.mission == null or intro or rite_plate_up():
		return Rect2()  # v0.11.1: the stack is not drawn during the intro, so it keeps nothing clear (nor under a rite's win plate, god P3)
	var right := 0.0
	var bottom := 0.0
	var hint := hint_rect()  # measured once: the how-to-win plate wraps its words, and the wishes' plate sits under it
	for r: Rect2 in [objective_rect(), hint, _task_plate(hint), _wishes_plate(hint)]:
		if r.has_area():
			right = maxf(right, r.end.x)
			bottom = maxf(bottom, r.end.y)
	if right <= 0.0:
		return Rect2()
	return Rect2(0.0, 0.0, right + STACK_PAD, bottom + STACK_PAD)


## The wishes heard (v0.11 M1, spec §5.2) as [text, state] rows, state "open", "granted" or "failed"; none off the board.
func wish_rows() -> Array:
	return _frame_wishes if _frame_wishes != null else _build_wish_rows()


func _build_wish_rows() -> Array:
	var rows := []
	if _rules == null or _rules.descent == null:
		return rows
	for w in _rules.descent.wishes:
		rows.append([w.hud_text(_rules), Wish.state_name(w.status, w.status == Objective.Status.PENDING and w.def != null and w.def.keep and w.held())])
	return rows


## "Wishes: K of N granted" (v0.11.1 §1.1): K granted of the N heard; with a wish held (Wish Rework §10) "Wishes: K granted, H held of N";
## "" off the board or with none heard.
func wish_summary() -> String:
	var rows := wish_rows()
	if rows.is_empty():
		return ""
	var held := _held(rows)
	if held > 0:
		return "Wishes: %d granted, %d held of %d" % [_granted(rows), held, rows.size()]
	return "Wishes: %d of %d granted" % [_granted(rows), rows.size()]


## How many of the wish rows are held (a keep wish whose thing is safe, not yet confirmed).
func _held(rows: Array) -> int:
	var held := 0
	for row: Array in rows:
		if String(row[1]) == "held":
			held += 1
	return held


## How many of the wish rows are granted.
func _granted(rows: Array) -> int:
	var granted := 0
	for row: Array in rows:
		if String(row[1]) == "granted":
			granted += 1
	return granted


## What to do for each wish heard (Discord #ideas "Wish not clear", 2026-11-19): WishDef.how, row for row with wish_rows(), ""
## for a wish no longer open (granted or failed: nothing left to do) or one with no how-line. Drawn on the prayers plate only
## (_draw_prayers()); the wish rows in the left stack stay one line each, so the stack keeps clear of the missions' camera
## spots (the user, 2026-11-27).
func wish_hows() -> Array:
	var out := []
	if _rules == null or _rules.descent == null:
		return out
	for w in _rules.descent.wishes:
		out.append(w.def.how if w.def != null and w.status == Objective.Status.PENDING else "")
	return out


## The first open wish's how-line, "" for none (the hint's line once the main objective is done, MissionHints.wishes_line()).
func first_how() -> String:
	for how: String in wish_hows():
		if how != "":
			return how
	return ""


## The wishes' rows as drawn: collapsed, the one summary row (never nothing: a failed wish still shows in the count).
func wish_rows_shown() -> Array:
	var rows := wish_rows()
	if details or rows.is_empty():
		return rows
	return [[wish_summary(), "granted" if _granted(rows) == rows.size() else "open"]]


## Where the wishes' rows start (v0.11 M1): under the how-to-win plate, or where it would be with no line.
func wishes_top() -> float:
	return _wishes_top_under(hint_rect())


## Where the wishes' rows start under a how-to-win plate `hint` already measured (v0.11 M6's final review): the one rule wishes_top()
## and _wishes_plate() share.
func _wishes_top_under(hint: Rect2) -> float:
	var task := _task_plate(hint)
	if task.size != Vector2.ZERO:
		return task.end.y + 4.0  # the task line sits between the how-to-win plate and the wishes
	return hint.end.y + 4.0 if hint.size != Vector2.ZERO else hint_top()


## The ASCEND plate is up (spec §6): a board night's main objective done, the night not over.
func ascend_shown() -> bool:
	return _rules != null and _rules.descent != null and _rules.main_done and not _rules.finished


func ascend_rect() -> Rect2:
	var wide := maxf(ASCEND_SIZE.x, UiTheme.width(ASCEND_TEXT, UiTheme.TEXT_L) + 6.0 + plate_size(ASCEND_KEY).x + 24.0)
	wide = ceilf(wide * 0.5) * 2.0
	return Rect2(roundf((_view().x - wide) * 0.5), _bottom(ASCEND_TOP, ASCEND_SIZE.y), wide, ASCEND_SIZE.y)


## The believer view's gold head marks (B): one pip over every living believer, unlabelled; none with the view off.
func believer_tags() -> Array[MapTag]:
	var out: Array[MapTag] = []
	if not believer_view or _crowd == null:
		return out
	for p in _crowd.citizens:
		if is_instance_valid(p) and p.is_alive() and p.profile != null and p.profile.faith == CitizenProfile.Faith.BELIEVER:
			var m := MapTag.pip(p, BELIEVER_COL)
			m.lift = BELIEVER_LIFT
			out.append(m)
	return out


## Everything on the map's tag layer (v0.11 M1): the director's tags, then the wishes' (spec §5.1), so a crowded view keeps
## the mission's own labels.
func all_tags(with_believers := true) -> Array[MapTag]:
	var t__ := BPFhud.begin()
	var r__: Array[MapTag] = all_tags__hud(with_believers)
	BPFhud.add(&"f:hud.all_tags", t__)
	BPFhud.count(&"nf:hud.all_tags")
	return r__


func all_tags__hud(with_believers := true) -> Array[MapTag]:
	var out: Array[MapTag] = []
	if _rules == null:
		return out
	if with_believers:
		out.append_array(believer_tags())  # under the mission's own marks
	if _rules.director != null:
		out.append_array(_rules.director.tags())
		out.append_array(_rules.director.inside_tags())  # t2review A: a building holding someone whose death loses, DO NOT DESTROY
	if _rules.lantern != null:
		out.append_array(_rules.lantern.tags())  # v0.11.2: the Herald and the Bearer, after the mission's own, before the wishes'
	if _crowd != null:
		out.append_array(_crowd.thought_tags())  # Town Suspicion: a witness's thought, after the Lantern's, before the descent's
	if _rules.descent != null:
		out.append_array(_rules.descent.tags())
	if _crowd != null and _crowd.guard_jobs != null:
		out.append_array(_crowd.guard_jobs.tags())  # soldier duties: each live job's tags, after the mission's own
	return MapTag.shown(out)  # 2026-11-17 tag fix: a tag over a person no one can see is never drawn


## The tags the covered-outline layer reads (TagOutlines.refresh): the mission's own, never the believer pips -- they would take its
## slots in tag order and colour a person gold.
func outline_tags() -> Array[MapTag]:
	return all_tags(false)


## The tags the legend lists: the map's, without the believer view's gold marks.
func legend_tags() -> Array[MapTag]:
	return all_tags(false)


## World pixels to the interface's units: where the tags, and what else is drawn over the town (TalkLayer), find their people.
func world_xf() -> Transform2D:
	return _world_xf()


## The camera's canvas transform of the world the HUD marks (ground-side screen points to HUD px).
func _world_xf() -> Transform2D:
	if world_viewport != null and is_instance_valid(world_viewport) and world_viewport.is_inside_tree():
		return WorldView.world_xf(world_viewport)
	return get_viewport().get_canvas_transform() if is_inside_tree() else Transform2D.IDENTITY


## The waiting timed wish whose tag is within ENGAGE_PX of the screen point `point` (spec §5.2: clicking its tag engages it),
## as its index among the night's wishes; -1 for none.
func wish_at(point: Vector2) -> int:
	if _rules == null or _rules.descent == null:
		return -1
	var xf := _world_xf()
	var wishes := _rules.descent.wishes
	for i in wishes.size():
		if not wishes[i].waiting():
			continue
		for tag in MapTag.shown(wishes[i].tags()):
			if tag.valid() and tag_point(tag, xf).distance_to(point) <= ENGAGE_PX:
				return i
	return -1


## The ascent begins (v0.11 M1, spec §6): a column of light over the ground point `at`.
## god P3 (MS §5, plan P3-18): `width_scale` widens the column -- a won rite's is Mission.RITE_RISE, twice the ascent's. 1.0 draws exactly as before.
func rise(at: Vector2, width_scale := 1.0) -> void:
	_rise_at = at
	_rise_age = 0.0
	_rise_scale = width_scale


## How wide the column is drawn relative to the ascent's (god P3).
func rise_scale() -> float:
	return _rise_scale


func rising() -> bool:
	return _rise_at != Vector2.INF and _rise_age < RISE_SECONDS


## The Gaze bar shows (v0.11 M1): the director keeps a Gaze, and the Banishing Rite is not showing in its place (review
## focus 1: a Tier 5 town has the rite, and both sit under the clock).
func gaze_bar_shown() -> bool:
	return gaze_of(_rules) >= 0.0 and rite_text() == ""


## The Gaze bar's box, a little grown; Rect2() while it is not shown (a tutorial card points at it). TUT-4: The Warning keeps none.
func gaze_rect() -> Rect2:
	if _rules == null or not gaze_bar_shown():
		return Rect2()
	return _on_view(Rect2(Vector2(roundf((_view().x - GAZE_BAR.x) * 0.5), GAZE_TOP), GAZE_BAR).grow(3.0))


## The screen size this HUD lays out for (the area): what the tutorial hands the plate functions that take a width.
func view_size() -> Vector2:
	return _view()


## `r` cut to the screen; Rect2() when nothing of it is on screen.
func _on_view(r: Rect2) -> Rect2:
	var cut := Rect2(Vector2.ZERO, _view()).intersection(r)
	return cut if cut.has_area() else Rect2()


## Half the width of a person's mark box (the diamond and the body under it), and how far under the diamond's tip the body goes (screen px).
const MARK_BOX_HALF := 12.0
const MARK_BODY := 26.0


## A person's mark on screen as a box: the diamond over the head and the body under it. Rect2() for null, a freed or dead person, one whose
## body is not drawn (indoors, faded) or one off screen. `p` is a Variant: a freed Object is read through is_instance_valid() only.
func mark_rect(p: Variant) -> Rect2:
	if not is_instance_valid(p) or not (p is DummyEnemy):
		return Rect2()
	var who := p as DummyEnemy
	if not who.is_alive() or not who.tag_drawn():
		return Rect2()
	var c := tag_point(MapTag.person(who, Color.WHITE), _world_xf())
	return _on_view(Rect2(c - Vector2(MARK_BOX_HALF, MARK_R + 3.0), Vector2(MARK_BOX_HALF * 2.0, MARK_R * 2.0 + 3.0 + MARK_BODY)))


## A ground rectangle's box on screen (its four corners through the camera); Rect2() when it is empty or off screen.
func world_rect(ground: Rect2) -> Rect2:
	if not ground.has_area():
		return Rect2()
	var xf := _world_xf()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for corner: Vector2 in [ground.position, Vector2(ground.end.x, ground.position.y), ground.end, Vector2(ground.position.x, ground.end.y)]:
		var s := xf * Iso.ground_to_screen(corner)
		lo = lo.min(s)
		hi = hi.max(s)
	return _on_view(Rect2(lo, hi - lo))


## The tag on the map nearest the view's centre in this frame's layout: its diamond and, if its label shows, the label. Rect2() with none on screen.
func nearest_tag_rect() -> Rect2:
	if _rules == null:
		return Rect2()
	var layout: Array = _layout if not _layout.is_empty() else _lay_out_tags()
	var mid := _view() * 0.5
	var best := Rect2()
	var best_d := INF
	for e: Dictionary in layout:
		if String(e.mode) != "map":
			continue
		var c: Vector2 = e.c
		var d := c.distance_to(mid)
		if d >= best_d:
			continue
		var t: MapTag = e.tag
		var box := Rect2(c - Vector2.ONE * t.size, Vector2.ONE * t.size * 2.0).grow(3.0)
		if bool(e.show):
			box = box.merge(e.label as Rect2)
		var cut := _on_view(box)
		if cut.has_area():
			best = cut
			best_d = d
	return best


## "Gaze 12%" for a scored mission's panel (v0.11 M1: Tier 5's Gaze in Last Judgement and Act III); "" with no Gaze.
func gaze_readout() -> String:
	var f := gaze_of(_rules)
	return "" if f < 0.0 else "Gaze %d%%" % roundi(f * 100.0)


## The escapes that lose this act (v0.09): its EscapeLimitObjective's limit (Act III's is the night's own, lower when
## the Prince escaped), else the single missions' 50.
func escape_limit() -> int:
	for o in _rules.objectives:
		if o is EscapeLimitObjective:
			return (o as EscapeLimitObjective).limit
	return Rules.ESCAPE_LIMIT


## Something is tagged (v0.10 M6; v0.11 M1 the wishes too): the tags follow people and the camera, so their layer redraws.
static func tags_shown(rules: Rules) -> bool:
	if rules == null:
		return false
	if rules.director != null and not rules.director.tags().is_empty():
		return true
	if rules.lantern != null and not rules.lantern.tags().is_empty():
		return true
	return rules.descent != null and not rules.descent.tags().is_empty()


## How full Halcyon's Gaze is (v0.10), or -1.0 when the mission's director keeps none.
static func gaze_of(rules: Rules) -> float:
	if rules == null or rules.director == null or rules.director.gaze == null:
		return -1.0
	return rules.director.gaze.fraction()


func _draw_gaze(w: float) -> void:
	var f := gaze_of(_rules)
	if not gaze_bar_shown():
		return
	var at := Vector2(roundf((w - GAZE_BAR.x) * 0.5), GAZE_TOP)
	draw_rect(Rect2(at, GAZE_BAR), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(at, Vector2(roundf(GAZE_BAR.x * f), GAZE_BAR.y)), UiTheme.COL_GOLD.lerp(UiTheme.COL_BAD, f))


## The tags on the map (v0.10 M6, spec §2.3): each one's footprint outline and, while on screen, its diamond, then the
## labels kept for them, after every diamond so that no tag's diamond or outline hides another's label. Lays the frame's
## tags out first (tag_layout()). v0.11 M6: the live stack is the layout's keepout (stack_rect()), so no tag, label or arrow hides under it;
## the timeline strip and the slot bar count as placed for labels (the final review), so no plate is drawn over them.
func _draw_tags() -> void:
	var t__ := BPFhud.begin()
	_draw_tags__hud()
	BPFhud.add(&"f:hud._draw_tags", t__)
	BPFhud.count(&"nf:hud._draw_tags")


func _draw_tags__hud() -> void:
	var xf := _world_xf()
	# v0.11.1 §3: the hover comes from the previous frame's arrows (cheap, one frame late), read before the layout is replaced.
	_layout = _lay_out_tags()
	# Outlines and diamonds first, then the labels over them all, so no later tag's diamond hides a label kept for an
	# earlier one.
	for e: Dictionary in _layout:
		var t: MapTag = e.tag
		if t.outline.has_area():
			_draw_outline(t.outline, xf, t.color)
		if String(e.mode) == "map":
			var shape := mark_shape(e.c, t.size)
			_canvas.draw_colored_polygon(shape, t.color)
			shape.append(shape[0])
			_canvas.draw_polyline(shape, MARK_EDGE, 1.0)
			if t.ring >= 0.0:
				_draw_ring(e.c, t)
	for e: Dictionary in _layout:
		if String(e.mode) == "map" and bool(e.show):
			var t: MapTag = e.tag
			_plate((e.label as Rect2).position, t.label, t.color)


## The frame's tag layout (tag_layout()) with the HUD's own plates kept clear: the stack as the keepout, the strip, the slot bar and the chain plate
## as plates no label may cover, and the chain plate also as a place no arrow or diamond may sit (god P3, task 5 review I1).
func _lay_out_tags() -> Array:
	var t__ := BPFhud.begin()
	var r__: Array = _lay_out_tags__hud()
	BPFhud.add(&"f:hud._lay_out_tags", t__)
	BPFhud.count(&"nf:hud._lay_out_tags")
	return r__


func _lay_out_tags__hud() -> Array:
	var xf := _world_xf()
	# v0.11.1 §3: the hover comes from the previous frame's arrows (cheap, one frame late), read before the layout is replaced.
	var hover := _hover_point()
	var taken: Array[Rect2] = [events_rect(_view().x), slots_rect()]
	taken.append_array(overlay_rects())
	var out := tag_layout(all_tags(), xf, _view(), stack_rect(), taken, hover, details)
	return out


## A tag's ring (god P3, MS §2, §3.4): a dark circle round the diamond and, over it, a red arc filling clockwise from the top as `t.ring` goes 0 to 1 --
## a countdown's progress on a moving target. A tag with no ring (-1, the default) draws exactly as before.
func _draw_ring(c: Vector2, t: MapTag) -> void:
	var r := t.size + 3.0
	_canvas.draw_arc(c, r, 0.0, TAU, 32, Color(0.0, 0.0, 0.0, 0.6), 3.0)
	if t.ring > 0.0:
		_canvas.draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(t.ring, 0.0, 1.0), 32, UiTheme.COL_BAD, 2.0)


## The tags outside the frame (v0.10 M6): an arrow at the frame's edge for each, its label beside it. Every arrow first, then
## every shown label, so no arrow's disc clips a label. Drawn straight after the tags, under the HUD's panels, so the
## objectives, the hint and the status stay readable (their plates are translucent: an arrow behind one shows through).
func _draw_tag_arrows() -> void:
	var t__ := BPFhud.begin()
	_draw_tag_arrows__hud()
	BPFhud.add(&"f:hud._draw_tag_arrows", t__)
	BPFhud.count(&"nf:hud._draw_tag_arrows")


func _draw_tag_arrows__hud() -> void:
	for e: Dictionary in _layout:
		if String(e.mode) == "arrow":
			var t: MapTag = e.tag
			_draw_arrow(e.arrow, e.dir, t.color, t.color.darkened(0.4))
	for e: Dictionary in _layout:
		if String(e.mode) == "arrow" and bool(e.show):
			var t: MapTag = e.tag
			_plate((e.label as Rect2).position, t.label, t.color)


## Where the mouse is, for the arrows' hover (v0.11.1 §3): Vector2.INF unless the last layout held an arrow and the labels are not all
## showing anyway (`details`).
func _hover_point() -> Vector2:
	if details or not is_inside_tree():
		return Vector2.INF
	for e: Dictionary in _layout:
		if String(e.mode) == "arrow":
			return WorldView.mouse_in_view(self)
	return Vector2.INF


## The index in `layout` of the arrow whose disc (tip - dir * 5) the point `hover` is within ARROW_HOVER_PX of -- the nearest, one only --
## and which has a label to show; -1 for none (v0.11.1 §3).
static func hovered_arrow(layout: Array, hover: Vector2) -> int:
	var t__ := BPFhud.begin()
	var r__: int = hovered_arrow__hud(layout, hover)
	BPFhud.add(&"f:hud.hovered_arrow", t__)
	BPFhud.count(&"nf:hud.hovered_arrow")
	return r__


static func hovered_arrow__hud(layout: Array, hover: Vector2) -> int:
	var best := -1
	var near := ARROW_HOVER_PX + 0.001
	if hover == Vector2.INF:
		return best
	for i in layout.size():
		var e: Dictionary = layout[i]
		if String(e.mode) != "arrow" or (e.tag as MapTag).label == "":
			continue
		var d := hover.distance_to((e.arrow as Vector2) - (e.dir as Vector2) * 5.0)
		if d < near:
			near = d
			best = i
	return best


## A ground footprint's outline (v0.10 M6): its diamond on the ground, through the camera `xf`, 1 px in `col`.
func _draw_outline(r: Rect2, xf: Transform2D, col: Color) -> void:
	var pts := PackedVector2Array()
	for g: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]:
		pts.append((xf * Iso.ground_to_screen(g)).round())
	_canvas.draw_polyline(pts, col, 1.0)


## The diamond a tag is drawn as, centred on `c` (screen pixels), `r` each way.
static func mark_shape(c: Vector2, r := MARK_R) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0.0, -r), c + Vector2(r, 0.0), c + Vector2(0.0, r), c + Vector2(-r, 0.0)])


## Where a tag's diamond sits on screen (v0.10 M6): its ground point raised `rise` world pixels, through the camera `xf`,
## then `lift` screen pixels up.
## 2026-11-17 tag fix: a tag on a person (`who`) is placed from the body as drawn, not from a ground point: with the person's lift
## (MapTag.PERSON_LIFT) its diamond's lower tip sits PERSON_GAP screen px over the top of the head (DummyEnemy.tag_top(): the drawn feet,
## the sort bias, the head's height, a power's lift) at every zoom -- a fixed 22 screen px floated over a far-out crowd and sank into the
## chest close in; with a lift of its own (the gaolers' plate at the feet) that lift is taken from the drawn feet.
static func tag_point(t: MapTag, xf: Transform2D) -> Vector2:
	if t.who != null and is_instance_valid(t.who) and t.who.is_inside_tree():  # out of the tree (a model world) nothing is drawn: its point
		if t.lift == MapTag.PERSON_LIFT and t.rise == 0.0:
			return (xf * t.who.tag_top() - Vector2(0.0, t.size + PERSON_GAP)).round()
		var feet := t.who.get_global_transform() * t.who._draw_origin
		return (xf * (feet - Vector2(0.0, t.rise)) - Vector2(0.0, t.lift)).round()
	return (xf * (Iso.ground_to_screen(t.at) - Vector2(0.0, t.rise)) - Vector2(0.0, t.lift)).round()


## Screen px between the top of a tagged person's head and the lower tip of its diamond.
const PERSON_GAP := 1.0
## How far (screen px) a tag may sit from where its person's body puts it before tag_faults() calls it a fault.
const TAG_TOLERANCE := 3.0


## The tag-on-person invariant (2026-11-17 tag fix), for the tests: one line per fault among `tags` (what the map shows, all_tags()) under the
## camera `xf`, empty when every tag on a person sits on that person's drawn body and that body is drawn. Checked against Godot's own mapping
## of the body to the screen (its global transform with canvas -- the world viewport's camera when hosted), not tag_point()'s, so a HUD
## that placed its tags with another transform than the one the world is drawn with fails here. `people` (the crowd's) catches a tag made
## from a point copied off a living person instead of the person, which nothing could hide when that person goes in or fades.
static func tag_faults(tags: Array[MapTag], xf: Transform2D, people: Array = [], tol := TAG_TOLERANCE) -> PackedStringArray:
	var out := PackedStringArray()
	for t in tags:
		if not t.valid():
			continue
		var what := "'%s' at %s" % [t.label, t.at]
		if t.who == null:
			if t.lift == MapTag.PERSON_LIFT and t.rise == 0.0:
				for v: Variant in people:
					if is_instance_valid(v) and (v as DummyEnemy).is_alive() and (v as DummyEnemy).ground_pos.distance_to(t.at) < 0.01:
						out.append("%s marks a person by a copied point: hand MapTag.person() the Person" % what)
						break
			continue
		if not is_instance_valid(t.who):
			out.append("%s marks a freed person" % what)
			continue
		if not t.who.tag_drawn():
			out.append("%s is shown over a person who is not drawn (visible %s, inside %s, alpha %.2f)" % [what, t.who.is_visible_in_tree(),
				t.who.get("inside"), t.who.modulate.a])
		if t.at.distance_to(t.who.ground_pos) > 0.01:
			out.append("%s is stale: its person stands at %s" % [what, t.who.ground_pos])
		var canvas := t.who.get_global_transform_with_canvas()
		var feet := canvas * t.who._draw_origin
		var k := canvas.get_scale().y
		var want := feet - Vector2(0.0, t.rise * k + t.lift)
		if t.lift == MapTag.PERSON_LIFT and t.rise == 0.0:
			want = feet - Vector2(0.0, (t.who.tag_head() + roundf(t.who._lift)) * k + t.size + PERSON_GAP)
		var c := tag_point(t, xf)
		if c.distance_to(want) > tol:
			out.append("%s: diamond at %s, its person's body puts it at %s (feet %s)" % [what, c, want.round(), feet.round()])
	return out


## The frame the tags' arrows keep to on a screen `view` wide and tall (v0.10 M6).
static func tag_frame(view: Vector2) -> Rect2:
	var bottom := minf(slot_top_in(view), view.y) - 4.0
	return Rect2(EDGE_MARGIN, TAG_TOP, view.x - 2.0 * EDGE_MARGIN, maxf(bottom - TAG_TOP, 1.0))


## A label's plate (v0.10 M6): its words' width and a pixel each side, PLATE_H tall -- the one measure tag_layout() and
## _plate() share, so a plate is drawn exactly where the layout placed it.
static func plate_size(text: String) -> Vector2:
	return Vector2(UiTheme.width(text, UiTheme.TEXT_S) + 2.0, PLATE_H)


## A label's plate (v0.10 M6): as wide as its words, PLATE_H tall, centred on `centre` and kept inside the screen.
static func label_rect(text: String, centre: Vector2, view: Vector2) -> Rect2:
	var box := plate_size(text)
	var at := (centre - box * 0.5).round()
	return Rect2(at.clamp(Vector2.ZERO, (view - box).max(Vector2.ZERO)), box)


## Where each tag goes this frame (v0.10 M6, spec §2.3), in the tags' order, as {tag, c, mode, arrow, dir, label, show}.
## - `c`: its diamond's centre on screen.
## - `mode`: "map" for its diamond where it is -- anywhere inside the screen for a tag without `edge`, and inside
##   tag_frame() for one with it; "arrow" for a tag with `edge` outside the frame (off screen, under the clock, or under
##   the slot row), an arrow on the frame's edge (`arrow` is its tip and `dir` its heading); "" for a tag without `edge`
##   off screen (only its outline may show).
## - `label`: its label's plate.
## - `show`: the label is drawn. Not when it has none, nor when its plate would overlap one placed before it: a director
##   lists its most important tags first, so a crowded view keeps their labels.
## A tag at no point is left out.
## v0.11 M6's final review: `taken`, the other HUD plates no label may cover (the timeline strip, the slot bar): each counts as a label
## already placed, and a map tag's plate that would lie over one first tries beside its diamond (_label_aside()); the arrows, the
## diamonds and the keepout's rules are as they were. Empty, the layout of old.
## v0.11 M6 (mission spec §6.4) `keepout`, the left HUD stack: empty, the layout of old exactly. Else (1) a tag with `edge` whose diamond
## lies inside it becomes an arrow on its border, where the line from the frame's centre to the diamond crosses it, its label beside the
## arrow toward the centre, clear of it (_label_beside()); (2) an arrow frame_point() would put on the frame's edge inside it slides to
## its border the same way; (3) it counts as a label already placed, so no plate is drawn over it; (4) a tag without `edge` inside it
## keeps its diamond, not its label; (5) a tag whose diamond is clear of it but whose plate over the diamond would lie under it takes
## its plate beside the diamond (_label_aside()).
## v0.11.1 §3: with `arrow_labels` false an off-screen tag's arrow shows no label plate unless `hover` (screen pixels) is within
## ARROW_HOVER_PX of its disc -- the nearest one only; a bare arrow's plate is never placed, so it blocks no label. The defaults
## (labels on, no hover) are v0.11's layout exactly.
## god P3 (task 5 review I1) `avoid`, the chain plate: empty, the layout as it was. Else an `edge` tag whose diamond lies under it becomes an arrow
## just above it, and an arrow whose tip would sit within ARROW_PAD of it moves up to ARROW_PAD above it, so the player can still see what he must chain.
static func tag_layout(tags: Array[MapTag], xf: Transform2D, view: Vector2, keepout := Rect2(), taken: Array[Rect2] = [],
		hover := Vector2.INF, arrow_labels := true, avoid := Rect2()) -> Array:
	var out := []
	var frame := tag_frame(view)
	var keep := keepout.has_area()
	var blocked: Array[Rect2] = []
	for r in taken:
		if r.has_area():
			blocked.append(r)
	for t in tags:
		if not t.valid():
			continue
		var c := tag_point(t, xf)
		if not t.edge and Rect2(Vector2.ZERO, view).has_point(c):
			c = c.clamp(Vector2.ONE * (t.size + 1.0), (view - Vector2.ONE * (t.size + 1.0)).max(Vector2.ONE * (t.size + 1.0)))  # a diamond at the screen's side stays whole
		var e := {"tag": t, "c": c, "mode": "", "arrow": Vector2.INF, "dir": Vector2.ZERO, "label": Rect2(), "show": false}
		var hidden := keep and t.edge and keepout.has_point(c)
		var under := avoid.has_area() and t.edge and avoid.has_point(c)
		if (frame.has_point(c) and not hidden and not under) or (not t.edge and Rect2(Vector2.ZERO, view).has_point(c)):
			e.mode = "map"
			e.label = label_rect(t.label, c - Vector2(0.0, t.size + LABEL_GAP + PLATE_H * 0.5), view)
			if keep and not keepout.has_point(c) and (e.label as Rect2).intersects(keepout):
				e.label = _label_aside(t.label, c, t.size, keepout, view)
			for b in blocked:
				if (e.label as Rect2).intersects(b):
					e.label = _label_aside(t.label, c, t.size, b, view)
		elif t.edge:
			var tip := frame_point(c, frame, keepout)
			if avoid.has_area() and (under or Rect2(tip - Vector2.ONE * ARROW_PAD, Vector2.ONE * ARROW_PAD * 2.0).intersects(avoid)):
				tip = Vector2(clampf(tip.x, frame.position.x, frame.end.x), avoid.position.y - ARROW_PAD)
			var d := (c - frame.get_center()).normalized()
			var reach := ARROW_REACH + absf(d.x) * plate_size(t.label).x * 0.5 \
				+ absf(d.y) * PLATE_H * 0.5
			e.mode = "arrow"
			e.arrow = tip
			e.dir = d
			e.label = label_rect(t.label, tip - d * reach, view)
			if keep and (e.label as Rect2).intersects(keepout):
				e.label = _label_beside(t.label, tip, d, keepout, view)
		out.append(e)
	# Which labels show, in the tags' order: a label that would overlap one placed before it (or the keepout or a taken plate) stays off.
	var placed: Array[Rect2] = []
	if keep:
		placed.append(keepout)
	for r in blocked:
		placed.append(r)
	var hovered := -1 if arrow_labels else hovered_arrow(out, hover)
	for i in out.size():
		var e: Dictionary = out[i]
		if String(e.mode) == "" or (e.tag as MapTag).label == "":
			continue
		if String(e.mode) == "arrow" and not arrow_labels:
			e.show = i == hovered
			continue
		var r: Rect2 = e.label
		var clear := true
		for p in placed:
			clear = clear and not r.intersects(p)
		if not clear and String(e.mode) == "arrow":  # two arrows side by side: the later one's words slide off the first's before they are dropped
			r = _slid_clear(r, placed, view)
			clear = r.has_area()
			if clear:
				e.label = r
		if clear:
			placed.append(r)
			e.show = true
	return out


## The plate `r` moved sideways, by the least that clears every plate in `placed` and at most LABEL_SLIDE, inside the screen; Rect2() if
## nothing near is free.
static func _slid_clear(r: Rect2, placed: Array[Rect2], view: Vector2) -> Rect2:
	var best := Rect2()
	for p in placed:
		if not r.intersects(p):
			continue
		for x: float in [floorf(p.position.x - r.size.x - 1.0), ceilf(p.end.x + 1.0)]:
			var to := Rect2(Vector2(x, r.position.y), r.size)
			var free := absf(x - r.position.x) <= LABEL_SLIDE and x >= 0.0 and to.end.x <= view.x
			for q in placed:
				free = free and not to.intersects(q)
			if free and (not best.has_area() or absf(x - r.position.x) < absf(best.position.x - r.position.x)):
				best = to
	return best


## Where the arrow for a point outside `frame` sits (v0.10 M6): on the line from the frame's centre to it, on the frame's edge. v0.11
## M6: one that would land inside `keepout` -- or a point inside it -- sits where that line first meets the keepout's border instead.
static func frame_point(point: Vector2, frame: Rect2, keepout := Rect2()) -> Vector2:
	var mid := frame.get_center()
	var d := point - mid
	var half := frame.size * 0.5
	var k := 1.0
	if absf(d.x) > half.x:
		k = half.x / absf(d.x)
	if absf(d.y) * k > half.y:
		k = half.y / absf(d.y)
	var tip := mid + d * k
	if keepout.has_area() and (keepout.grow(0.5).has_point(tip) or keepout.has_point(point)):
		return _keepout_point(mid, d, keepout, tip)
	return tip


## A map tag's label moved out of `keepout` (v0.11 M6): its plate over the diamond would lie under the stack, so it goes to the diamond's
## right, else below it; the plate over it again (and so no label, the keepout counting as placed) when neither is clear.
static func _label_aside(text: String, c: Vector2, mark: float, keepout: Rect2, view: Vector2) -> Rect2:
	var wide := plate_size(text).x
	var centres: Array[Vector2] = [c + Vector2(mark + LABEL_GAP + wide * 0.5, 0.0), c + Vector2(0.0, mark + LABEL_GAP + PLATE_H * 0.5)]
	for centre in centres:
		var r := label_rect(text, centre, view)
		if not r.intersects(keepout):
			return r
	return label_rect(text, c - Vector2(0.0, mark + LABEL_GAP + PLATE_H * 0.5), view)


## An arrow's label moved out of `keepout` (v0.11 M6): a plate beside the arrow's disc, to its right and level with it, and no higher
## than the keepout's bottom while it still lies within the keepout's width -- where label_rect()'s plate, centred away from the tip
## along its heading, would straddle the stack's border (an arrow bound mostly up or left).
static func _label_beside(text: String, tip: Vector2, d: Vector2, keepout: Rect2, view: Vector2) -> Rect2:
	var box := plate_size(text)
	var disc := tip - d * 5.0
	var at := Vector2(disc.x + 11.0, disc.y - box.y * 0.5)
	if at.x < keepout.end.x:
		at.y = maxf(at.y, keepout.end.y + 1.0)
	return Rect2(at.round().clamp(Vector2.ZERO, (view - box).max(Vector2.ZERO)), box)


## Where the line from `mid` along `d` first meets `keepout`'s border (v0.11 M6): its right edge or its bottom, whichever comes first --
## the stack sits in the screen's top-left corner, the frame's centre below and right of it. The final review's guard: a line that
## never meets either (a keepout reaching past the frame's centre, or a zero heading -- neither happens with the HUD's stack, which
## stops well short of the centre) gets `fallback`, the frame's own edge point, never the centre of the screen.
static func _keepout_point(mid: Vector2, d: Vector2, keepout: Rect2, fallback: Vector2) -> Vector2:
	var best := INF
	if d.x < 0.0:
		var k := (keepout.end.x - mid.x) / d.x
		var y := mid.y + d.y * k
		if k > 0.0 and y >= keepout.position.y - 0.01 and y <= keepout.end.y + 0.01:
			best = minf(best, k)
	if d.y < 0.0:
		var k := (keepout.end.y - mid.y) / d.y
		var x := mid.x + d.x * k
		if k > 0.0 and x >= keepout.position.x - 0.01 and x <= keepout.end.x + 0.01:
			best = minf(best, k)
	return mid + d * best if best != INF else fallback


## The UI area the HUD lays out in: the Control's size once laid out, else the area UiScale reports (640 x 360 unexpanded and in tests).
func _view() -> Vector2:
	var area := UiScale.area()
	return Vector2(size.x if size.x > 1.0 else area.x, size.y if size.y > 1.0 else area.y)


## A block of `h` units, laid out for 640 x 360 with its top at design `y`, kept the same distance from the area's bottom edge: its top.
func _bottom(y: float, h: float) -> float:
	return UiScale.anchor(Rect2(0.0, y, 1.0, h), UiScale.Anchor.BOTTOM, _view()).position.y


## The same for a block that stays in the area's vertical middle (the prayers, the rite's win plate).
func _middle(y: float, h: float) -> float:
	return UiScale.anchor(Rect2(0.0, y, 1.0, h), UiScale.Anchor.CENTRE, _view()).position.y


## Where the slot row's top is on this area: SLOT_TOP from the bottom edge.
func slot_top() -> float:
	if bar != null:
		return bar.rect(_view()).position.y
	return _bottom(SLOT_TOP, SLOT_SIZE)


## slot_top() for a screen of `view` units.
static func slot_top_in(view: Vector2) -> float:
	return UiScale.anchor(Rect2(0.0, SLOT_TOP, 1.0, SLOT_SIZE), UiScale.Anchor.BOTTOM, view).position.y


## The city's state, top right, as [text, colour] pieces: each figure wears the colour of the stability part it
## drives, so the player can tell which number moves which part of the bar.
## The alarm stage's colour on the status line (v0.04), calm to red.
const STAGE_COLS := [Color("9a9484"), Color("e8e2d0"), Color("d8b23a"), Color("ff8a3a"), Color("c8342a"), Color("ff4a4a")]


func status_segments() -> Array:
	var t__ := BPFhud.begin()
	var r__: Array = status_segments__hud()
	BPFhud.add(&"f:hud.status_segments", t__)
	BPFhud.count(&"nf:hud.status_segments")
	return r__


func status_segments__hud() -> Array:
	var stage := [_crowd.alarms.stage_name(), STAGE_COLS[_crowd.alarms.stage]]
	if not details:
		return [stage]  # v0.11.1: collapsed, only the alarm stage, the one figure that warns
	return [
		["Citizens %d" % _crowd.alive_citizens(), UiTheme.STABILITY_COLS[0]],
		["Soldiers %d" % _crowd.alive_soldiers(), UiTheme.STABILITY_COLS[3]],
		["Destroyed %d" % _rules.buildings_down, UiTheme.STABILITY_COLS[1]],
		stage,
	]


func status_text() -> String:
	var parts := PackedStringArray()
	for seg: Array in status_segments():
		parts.append(String(seg[0]))
	return "   ".join(parts)


## What a slot is: ready to cast, waiting out a cooldown, or waiting for the power now playing. Being the picked one is a separate
## question -- a picked slot still has to show its own cooldown, which it did not when this answered "picked".
func slot_state(slot: int) -> String:
	var reason := _rules.refusal(slot)
	return "ready" if reason == "" else reason


## Is this the slot the player has picked?
func is_picked(slot: int) -> bool:
	return _aim != null and _aim.slot == slot


## Where slot `i` is drawn -- the one geometry both the drawing and the mouse use.
func slot_rect(i: int) -> Rect2:
	var count := _rules.loadout.size()
	var card := slot_w()
	var total := float(count) * card + float(maxi(count - 1, 0)) * SLOT_GAP
	var left := roundf((_view().x - total) * 0.5)
	return Rect2(Vector2(left + float(i) * (card + SLOT_GAP), slot_top()), Vector2(card, SLOT_SIZE))


## How wide each card is: as wide as the row's room allows (SLOT_MARGIN in from each side), from SLOT_W (six on a 640 screen) to SLOT_W_MAX.
func slot_w() -> float:
	var count := maxi(_rules.loadout.size(), 1)
	var room := _view().x - 2.0 * SLOT_MARGIN - SLOT_GAP * float(count - 1)
	return clampf(floorf(room / float(count)), SLOT_W, SLOT_W_MAX)


## How wide a power's name may run on its card, beside the icon.
func name_room() -> float:
	return slot_w() - SLOT_SIZE - 6.0


## The slot bar (v0.11 M6's final review): every slot's rectangle in one, Rect2() with none -- tag_layout() keeps the labels off it.
func slots_rect() -> Rect2:
	var t__ := BPFhud.begin()
	var r__: Rect2 = slots_rect__hud()
	BPFhud.add(&"f:hud.slots_rect", t__)
	BPFhud.count(&"nf:hud.slots_rect")
	return r__


func slots_rect__hud() -> Rect2:
	if bar != null:
		return bar.rect(_view())
	var out := Rect2()
	for i in _rules.loadout.size():
		out = slot_rect(i) if i == 0 else out.merge(slot_rect(i))
	return out


## The power's name in slot `i` as its card shows it: broken at its words into NAME_LINES lines of name_room(). Whole whenever it can be; only a
## row too crowded for it (six cards at 640 units) runs a long last line into the first word and trims its letters.
func slot_name_lines(i: int) -> PackedStringArray:
	if i < 0 or i >= _slot_names.size():
		return PackedStringArray()
	var room := name_room()
	var key := "%d|%d" % [i, int(room)]
	if _name_lines.has(key):
		return _name_lines[key]
	var lines := name_lines(_slot_names[i], room)
	_name_lines[key] = lines
	return lines


## A power's name broken at its words into at most NAME_LINES lines of `room` units. A third line is run into the second, and a line
## still too wide (one long word) loses its last letters (UiTheme.fit): only a card too narrow for the word does that.
static func name_lines(power_name: String, room: float) -> PackedStringArray:
	var lines := UiTheme.wrap(power_name, room, UiTheme.TEXT_S)
	if lines.size() > NAME_LINES:
		lines = PackedStringArray([lines[0], " ".join(lines.slice(1))])
	for j in lines.size():
		if UiTheme.width(lines[j], UiTheme.TEXT_S) > room:
			lines[j] = UiTheme.fit(lines[j], room, UiTheme.TEXT_S)
	return lines


## The power's name in slot `i` on one line (its lines joined).
func slot_name(i: int) -> String:
	return " ".join(slot_name_lines(i))


## The slot under a screen point, or -1.
func slot_at(point: Vector2) -> int:
	if bar != null:
		var hit := bar_hit(point)
		return int(hit.substr(5)) if hit.begins_with("tile:") else -1
	for i in _rules.loadout.size():
		if slot_rect(i).has_point(point):
			return i
	return -1


## What the bar has under a screen point: "tile:<slot>", "tab:<i>", "strip" or ""; "" on a night without a bar.
func bar_hit(point: Vector2) -> String:
	return bar.hit(point, _view()) if bar != null else ""


## The slot of the bar's tile under the mouse, -1 for none (the bar shown open only: the strip has no tiles to hover).
func _bar_hover() -> int:
	if bar == null or not bar.open or (not is_inside_tree() and WorldView.test_mouse == Vector2.INF):
		return -1
	var hit := bar_hit(WorldView.mouse_in_view(self))
	return int(hit.substr(5)) if hit.begins_with("tile:") else -1


## `quiet`: the banner comes with its own sound (a refused cast's buzz), so it does not ring ui_notice as well.
func push_banner(text: String, quiet := false) -> void:
	_banners.append([text, 0.0, quiet or _quiet_next_banner])
	if not quiet:
		_quiet_next_banner = false  # a quiet push (a why-not) leaves a surge's pending silence for the banner it was meant for


func banner_up() -> bool:
	return not _banners.is_empty()


## Drops every banner waiting or showing (a skipped opening's lines).
func drop_banners() -> void:
	_banners.clear()


func banners() -> PackedStringArray:
	var out := PackedStringArray()
	for b in _banners:
		out.append(String(b[0]))
	return out


## Cael's line (v0.10 M5): queued behind any still showing, as banners are.
func push_subtitle(text: String) -> void:
	_subtitles.append([text, 0.0])


func subtitles() -> PackedStringArray:
	var out := PackedStringArray()
	for s in _subtitles:
		out.append(String(s[0]))
	return out


## Who speaks, as the HUD names him.
static func speaker() -> String:
	return CampaignText.SPEAKER.to_upper()


## How wide a line is on screen: his name, the gap, then the line.
static func subtitle_width(text: String) -> float:
	return UiTheme.width(speaker(), UiTheme.TEXT_S) + SUBTITLE_GAP + UiTheme.width(text, UiTheme.TEXT_S)


## The tour's caption (v0.10 M6): Mission sets it every frame of the tour, and clears it when the camera lands.
func set_caption(text: String) -> void:
	_caption = text


## The tour's caption on screen now (v0.10 M6); "" for none.
func caption() -> String:
	return _caption


## The caption plate's top: CAPTION_TOP from the area's bottom edge, above the slot row.
func caption_top() -> float:
	return _bottom(CAPTION_TOP, 32.0)


## The tour's caption (v0.10 M6) on a dark plate centred above the slot row, with SKIP_TEXT dim under it.
func _draw_caption(w: float) -> void:
	if _caption == "":
		return
	var tw := UiTheme.width(_caption, UiTheme.TEXT_S)
	var sw := UiTheme.width(SKIP_TEXT, UiTheme.TEXT_S)
	var plate_w := maxf(tw, sw) + 16.0
	var top := caption_top()
	draw_rect(Rect2(roundf((w - plate_w) * 0.5), top, plate_w, 32.0), Color(0.03, 0.03, 0.05, 0.78))
	UiTheme.text(self, Vector2(roundf((w - tw) * 0.5), top + 14.0), _caption, UiTheme.TEXT_S)
	UiTheme.text(self, Vector2(roundf((w - sw) * 0.5), top + 27.0), SKIP_TEXT, UiTheme.TEXT_S, UiTheme.COL_DIM)


## Is this slot still red from a cast it could not take?
func flashing(slot: int) -> bool:
	return slot >= 0 and slot < _flash.size() and _flash[slot] > 0.0


func _on_cast_refused(slot: int, reason: String) -> void:
	if slot >= 0 and slot < _flash.size():
		_flash[slot] = FLASH_SECONDS
	if reason == "nobody":
		push_banner("NO ONE TO WHISPER TO", true)
	elif reason == "missed":
		# A live power's follow-up order that found nothing at the click (a Tide click on no fighter, a second word with nobody near).
		push_banner("NOTHING THERE TO COMMAND", true)
	elif reason == "might":
		push_banner("NOT ENOUGH MIGHT", true)
	elif reason == "sealed":
		push_banner("SEALED BY THE LANTERN", true)
	elif reason == "foe":
		push_banner("NO ONE THERE TO ATTACK", true)
	elif reason == "building":
		push_banner("NOTHING THERE TO BURN", true)
	elif reason == "unbound":
		# Bound in Law: a click on no one (or the same one twice).
		push_banner("NO ONE THERE TO BIND", true)
	elif reason == "far":
		push_banner("TOO FAR APART TO BIND", true)
	elif reason == "marked":
		push_banner("ALREADY MARKED", true)
	elif reason == "no_dead":
		push_banner("NO DEAD THERE", true)
	elif reason == "soul_gone":
		push_banner("THE SOUL HAS GONE", true)
	elif reason == "plan":
		# The Cube's Plan (Cube Awaken §5.1 item 5): the director words it; no power is cast until Begin.
		var plan_words := _rules.director.refused_words(slot, reason) if _rules.director != null else ""
		push_banner(plan_words if plan_words != "" else "POWERS WAIT FOR THE FIGHT", true)
	elif reason == "shaken":
		# v0.11 M5 (the final review): a director that knows why says so in place of the plain words, in one banner.
		var words := _rules.director.refused_words(slot, reason) if _rules.director != null else ""
		push_banner(words if words != "" else "THEY SHAKE OFF THE WHISPER", true)
	elif reason == "ground" or reason == "heavy":
		# The War Field (Crusade War): a cast aimed into Sanctified Ground, or at the ram; the director words it.
		var field_words := _rules.director.refused_words(slot, reason) if _rules.director != null else ""
		push_banner(field_words if field_words != "" else "NOT THERE", true)
	elif VEIL_REFUSALS.has(reason):
		push_banner(String(VEIL_REFUSALS[reason]), true)
	UiSound.play(&"ui_buzz")


## A cast landed (Rules.cast_made): the director says why it will not count, if it can (MissionDirector.why_not()), as one quiet banner. Free
## play, no director, the intro, a finished night and a queue already holding two banners show none (a reason shown late reads as the answer to
## the wrong cast); WhyNotGate keeps each cause to once in REPEAT seconds and any two apart by GAP.
func _on_cast_why(_slot: int, key: String, at: Vector2) -> void:
	if _rules == null or _rules.director == null or _rules.free_play or _rules.finished or intro or _banners.size() > 1:
		return
	var text := _rules.director.why_not(key, at)
	if _why.allow(text, _why_clock):
		last_why_not = text
		why_count += 1
		push_banner(text, true)


func _on_recharged(_slot: int) -> void:
	var frame := Engine.get_process_frames()
	if frame != _ready_rang:
		_ready_rang = frame
		UiSound.play(&"ui_ready")


func _on_surged() -> void:
	UiSound.play(&"ui_surge")
	_quiet_next_banner = true


## Everything the HUD shows, as one string. Cheap to build, and it means a still frame is not redrawn sixty
## times a second while a four-minute mission's effects are already busy.
func _signature() -> String:
	var t__ := BPFhud.begin()
	var r__: String = _signature__hud()
	BPFhud.add(&"f:hud._signature", t__)
	BPFhud.count(&"nf:hud._signature")
	return r__


func _signature__hud() -> String:
	var out := "%s|%s|%s|%d|%s" % [UiTheme.clock(_rules.time_left),
		objective_text() if _rules.mission.scored else str(_rows_now()), status_text(),
		roundi(_rules.stability.total() * 200.0), rite_text()]
	var events := event_rows()
	if not events.is_empty():
		out += "|" + str(events)
	out += "|" + clock_badge()  # v0.11.2: the Lantern's stage (the badge says which, the ring follows it)
	out += "|" + (_hint_now() if hint_shown() else "")
	out += "|" + _task_now()
	out += "|" + str(_war())  # the Crusade War's bar (empty for every other mission)
	out += "|" + _caption
	out += "|%s" % intro
	out += "|%s|%s|%s|%d" % [str(wish_rows()), ascend_shown(), praying, roundi(gaze_of(_rules) * 100.0)]
	out += "|%s|%s" % [details, wish_summary()]
	out += "|%s|%s" % [traits_plate_up(), traits_panel_rect()]  # Civilization Traits §6.2: the night plate's life and the TAB list's place
	out += "|%d|%s" % [int(_crowd.suspicion.value), _crowd.suspicion.state()]  # the town's suspicion gauge
	out += "|%s|%d" % [_view(), UiScale.k()]  # a resize or a new scale lays everything out again
	if believer_view and _aim != null:  # the aim's count follows the aim: its words and (only while there are words) where they are drawn
		var believers := _aim.believers_text()
		out += "|" + believers
		if believers != "":
			out += "|%s" % (_world_xf() * Iso.ground_to_screen(_aim.aim_at())).round()
	out += "|" + "/".join(_rite_lines)
	for i in (0 if bar != null else _rules.loadout.size()):  # a bar's signature covers its slots
		out += "%s%d%s%s," % [slot_state(i), roundi(_rules.cooldown_left(i) * 4.0), ("p%d" % _aim.mode_index()) if is_picked(i) else "",
			"f" if _rules.can_recast(i) else ""]  # the gold card of a power that takes a follow-up order
	if bar != null:
		out += "|%s|%d" % [bar.signature(_aim.slot if _aim != null else -1), _bar_hover()]
	return out


## What the tag layer shows, in short (board tags): the camera, the screen and every tag's fields -- everything
## tag_layout() lays the tags out from. Empty with nothing tagged. The values themselves: written out as a text they cost as much as drawing the tags.
func _tag_signature(with_stack := true) -> Array:
	var t__ := BPFhud.begin()
	var r__: Array = _tag_signature__hud(with_stack)
	BPFhud.add(&"f:hud._tag_signature", t__)
	BPFhud.count(&"nf:hud._tag_signature")
	return r__


func _tag_signature__hud(with_stack := true) -> Array:
	var tags := all_tags()
	if tags.is_empty():
		return []
	var xf := _world_xf()
	# v0.11 M6: the stack is the layout's keepout, so the layer redraws when its size changes (a wish row comes or goes); the final
	# review: the strip and the slot bar are placed for the labels, so the same for them (`with_stack` false leaves all three out).
	var out := [xf, _view(), stack_rect() if with_stack else Rect2()]
	if with_stack:
		out.append_array([events_rect(_view().x), slots_rect(), overlay_rects()])
	# v0.11.1 §3: which bare arrow the mouse is over (from the last layout: one frame late, no layout needed here) and whether all show.
	out.append_array([details, hovered_arrow(_layout, _hover_point())])
	for t in tags:
		# (its place on the screen, whole pixels: that is all the layout asks of where it is, and who walks comes to another pixel only every few frames; the body as drawn, a lift, a sort bias, moves it)
		out.append_array([tag_point(t, xf) if t.valid() else Vector2.INF, t.color.to_rgba32(), t.label, t.rise, t.lift, t.size, t.edge, t.outline,
			roundi(t.ring * 48.0)])  # god P3: a ring filling (a grip on a standing captive) redraws the layer
	return out


## The pause menu opens or closes over the HUD: the tag layer (the tags and their edge arrows) and Cael's subtitle plate are hidden while it is up. The mission is frozen, so
## the subtitle's clock does not run: it comes back where it was.
func set_pause_hidden(on: bool) -> void:
	_pause_hidden = on
	if _tag_layer != null:
		_tag_layer.visible = not on
	queue_redraw()


func pause_hidden() -> bool:
	return _pause_hidden


## The map's tags are on screen (covered-outline, TagOutlines traces them): the HUD and its tag layer shown (not hidden by the player,
## not under the pause menu).
func tag_layer_on() -> bool:
	if not is_inside_tree() or not is_visible_in_tree() or _tag_layer == null or not _tag_layer.is_visible_in_tree():
		return false
	return not (get_parent() is CanvasLayer and not (get_parent() as CanvasLayer).visible)


## The tag layer's drawing (board tags): the tags on the map (v0.10; M6) and their edge arrows. The layer sits behind the
## HUD, so they sit under every other HUD element -- the clock, the bars, the events, the objectives, the status, the
## banners, Cael's plate and the slots -- and never hide one.
func _draw_tag_layer() -> void:
	var t__ := BPFhud.begin()
	_draw_tag_layer__hud()
	BPFhud.add(&"f:hud._draw_tag_layer", t__)
	BPFhud.count(&"nf:hud._draw_tag_layer")


func _draw_tag_layer__hud() -> void:
	_canvas = _tag_layer
	_draw_tags()
	_draw_tag_arrows()
	_canvas = self


func _draw() -> void:
	var t__ := BPX140.begin()
	_draw__raw()
	BPX140.add(&"d:hud", t__)
	BPX140.count(&"nd:hud")


func _draw__raw() -> void:
	# Before the first layout pass a Control can still be 0 wide, and this one is centred on the screen.
	var w := _view().x
	_frame_wishes = _build_wish_rows()  # v0.11.1: the wish rows are built once a draw, not once a plate
	_draw_rise()
	_draw_believers_text()
	if clock_shown():
		_draw_clock(w)
	_draw_rite(w)
	if not intro and not rite_plate_up():
		_draw_play_plates(w)
	_draw_banners(w)
	if not _pause_hidden:
		_draw_subtitle(w)
	_draw_prayers(w)
	_draw_caption(w)
	_draw_rite_plate(w)  # god P3: a won rite's plate stands in place of the stack, the strip and the slots
	if not rite_plate_up():
		_draw_ascend()
		if bar != null:
			_draw_bar()
		else:
			_draw_slots(w)
	_frame_wishes = null


## The aim's believer count, beside the aim point.
func _draw_believers_text() -> void:
	if _aim == null:
		return
	var s := _aim.believers_text()
	if s == "":
		return
	var at := (_world_xf() * Iso.ground_to_screen(_aim.aim_at())).round() + Vector2(10.0, -10.0)
	UiTheme.text(self, at, s, UiTheme.TEXT_S, BELIEVER_COL)


## The night's clock: not in Remembrance, which has no night to count down.
func clock_shown() -> bool:
	return not _rules.free_play


func _draw_clock(w: float) -> void:
	var s := UiTheme.clock(_rules.time_left)
	var col := UiTheme.COL_TEXT
	if _rules.time_left <= HURRY_AT:
		# One pulse a second, so the last half minute is felt without a tween.
		col = UiTheme.COL_BAD if fmod(_rules.time_left, 1.0) > 0.5 else Color("ff8a72")
	var x := roundf((w - UiTheme.number_width(s)) * 0.5)
	draw_rect(Rect2(x - 7.0, 2.0, UiTheme.number_width(s) + 14.0, CLOCK_PLATE_H), UiTheme.COL_PANEL)  # a plate: 22 u digits over busy roofs read as 8s
	UiTheme.number(self, Vector2(x, CLOCK_BASE), s, UiTheme.TEXT_L, col)
	_draw_clock_lantern(x, UiTheme.number_width(s))


## The badge beside the clock while the Lantern hastens dawn (v0.11.2, spec 5.1): "x1.5" Stirring, "x2.0" Burning, with the multiplication sign
## when the pixel font has it (Decision 29); "" for Asleep, Blind and a night with no Lantern.
func clock_badge() -> String:
	if _rules == null or _rules.lantern == null:
		return ""
	var badge := _rules.lantern.badge()
	return badge.replace("x", String.chr(0xD7)) if badge != "" and UiTheme.font().has_char(0xD7) else badge


## The ring round the clock: the Lantern's gold at Stirring, red at Burning, transparent otherwise.
func clock_ring() -> Color:
	if _rules == null or _rules.lantern == null:
		return Color(0.0, 0.0, 0.0, 0.0)
	match _rules.lantern.stage:
		LanternWatch.Stage.STIRRING:
			return LANTERN_GOLD
		LanternWatch.Stage.BURNING:
			return LANTERN_RED
	return Color(0.0, 0.0, 0.0, 0.0)


## The ring, the drawn lantern mark left of it and the badge right of it, collapsed or not (TAB never hides them).
func _draw_clock_lantern(x: float, clock_w: float) -> void:
	var ring := clock_ring()
	if ring.a <= 0.0:
		return
	var plate := Rect2(x - 7.0, 2.0, clock_w + 14.0, CLOCK_PLATE_H)
	draw_rect(plate, ring, false, 1.0)
	var mark := Vector2(plate.position.x - 12.0, plate.position.y + roundf((CLOCK_PLATE_H - 10.0) * 0.5))  # a small lantern: the cap, the glass, the flame, the foot
	draw_rect(Rect2(mark + Vector2(2.0, 0.0), Vector2(4.0, 1.0)), ring)
	draw_rect(Rect2(mark + Vector2(1.0, 1.0), Vector2(6.0, 8.0)), Color(0.04, 0.04, 0.06, 0.8))
	draw_rect(Rect2(mark + Vector2(1.0, 1.0), Vector2(6.0, 8.0)), ring, false, 1.0)
	draw_rect(Rect2(mark + Vector2(3.0, 4.0), Vector2(2.0, 3.0)), ring)
	draw_rect(Rect2(mark + Vector2(1.0, 9.0), Vector2(6.0, 1.0)), ring)
	UiTheme.text(self, Vector2(plate.end.x + 5.0, plate.position.y + 14.0), clock_badge(), UiTheme.TEXT_S, ring)


## The Banishing Rite under the clock: the clergy gathering, then the rite's progress in RITE_BAR's steps; "" when
## there is nothing to show.
func rite_text() -> String:
	var rite := _crowd.rite if _crowd != null else null
	if rite == null:
		return ""
	match rite.state:
		BanishingRite.State.GATHERING:
			return "CLERGY GATHER %d/%d" % [mini(rite.in_ring(), BanishingRite.NEED), BanishingRite.NEED]
		BanishingRite.State.CHANTING:
			return "BANISHING RITE %d" % floori(rite.fraction() * RITE_BAR.x)
	return ""


func _draw_rite(w: float) -> void:
	var rite := _crowd.rite if _crowd != null else null
	if rite_text() == "":
		return
	var chanting := rite.state == BanishingRite.State.CHANTING
	var label := "BANISHING RITE" if chanting else rite_text()
	var plate_w := maxf(RITE_BAR.x, UiTheme.width(label, UiTheme.TEXT_S)) + 8.0
	draw_rect(Rect2(roundf((w - plate_w) * 0.5), RITE_TOP - 8.0, plate_w, 17.0 if chanting else 11.0), UiTheme.COL_PANEL)
	UiTheme.text(self, Vector2(roundf((w - UiTheme.width(label, UiTheme.TEXT_S)) * 0.5), RITE_TOP),
		label, UiTheme.TEXT_S, UiTheme.COL_GOLD if chanting else UiTheme.COL_DIM)
	if chanting:
		var at := Vector2(roundf((w - RITE_BAR.x) * 0.5), RITE_TOP + 3.0)
		draw_rect(Rect2(at - Vector2.ONE, RITE_BAR + Vector2(2.0, 2.0)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(at, Vector2(roundf(RITE_BAR.x * rite.fraction()), RITE_BAR.y)), UiTheme.COL_GOLD)


## The next timed events (v0.09), centred on a plate under the clock: the time dim, the label light.
func _draw_events(w: float) -> void:
	var rows := event_rows()
	if rows.is_empty():
		return
	var plate := events_rect(w)
	draw_rect(plate, UiTheme.COL_PANEL)
	var y := plate.position.y + 12.0
	for row: Array in rows:
		var clock := String(row[0])
		var x := plate.position.x + 4.0
		UiTheme.text(self, Vector2(x, y), clock, UiTheme.TEXT_S, UiTheme.COL_DIM)
		UiTheme.text(self, Vector2(x + UiTheme.width(clock + "  ", UiTheme.TEXT_S), y), String(row[1]), UiTheme.TEXT_S)
		y += ROW_H


func _draw_objectives() -> void:
	draw_rect(objective_panel(), UiTheme.COL_PANEL)
	UiTheme.text(self, Vector2(6.0, 14.0), objective_text(), UiTheme.TEXT_S)
	# The five-colour stability bar: one segment per part, each as wide as its weight.
	var at := Vector2(6.0, 21.0)
	var parts := [[_rules.stability.population, Stability.W_POPULATION],
		[_rules.stability.infrastructure, Stability.W_INFRASTRUCTURE],
		[_rules.stability.leadership, Stability.W_LEADERSHIP],
		[_rules.stability.military, Stability.W_MILITARY],
		[_rules.stability.resources, Stability.W_RESOURCES]]
	draw_rect(Rect2(at, STABILITY_BAR), Color(0, 0, 0, 0.6))
	var x := at.x
	for i in parts.size():
		var part: Array = parts[i]
		var full := STABILITY_BAR.x * float(part[1])
		draw_rect(Rect2(Vector2(x, at.y), Vector2(full * float(part[0]), STABILITY_BAR.y)), UiTheme.STABILITY_COLS[i])
		x += full
	UiTheme.text(self, Vector2(at.x + STABILITY_BAR.x + 5.0, at.y + 6.0),
		"Stability %d%%" % roundi(_rules.stability.total() * 100.0), UiTheme.TEXT_S)
	# The legend: a swatch and a short name for each part, in the bar's order (v0.11.1: expanded only; the H legend has it).
	var lx := 6.0
	for entry: Array in (LEGEND if details else []):
		draw_rect(Rect2(lx, 31.0, 5.0, 5.0), UiTheme.STABILITY_COLS[int(entry[1])])
		UiTheme.text(self, Vector2(lx + 7.0, 38.0), String(entry[0]), UiTheme.TEXT_S, UiTheme.COL_DIM)
		lx += 7.0 + UiTheme.width(String(entry[0]), UiTheme.TEXT_S) + 8.0
	var count := _rules.escaped_this_act()
	var limit := escape_limit()
	var escaped := "Escaped %d / %d" % [count, limit]
	var col := UiTheme.COL_BAD if count >= limit - 8 else UiTheme.COL_DIM
	var escaped_y := ESCAPED_Y if details else ESCAPED_Y_SHORT
	UiTheme.text(self, Vector2(6.0, escaped_y), escaped, UiTheme.TEXT_S, col)
	var gaze := gaze_readout()
	if gaze != "":
		# Tier 5's Gaze (v0.11 M1) beside the escapes, readable while the rite's plate takes the bar's place; v0.11.1: left of the cue.
		UiTheme.text(self, Vector2(cue_rect().position.x - 6.0 - UiTheme.width(gaze, UiTheme.TEXT_S), escaped_y), gaze,
			UiTheme.TEXT_S, UiTheme.COL_GOLD.lerp(UiTheme.COL_BAD, gaze_of(_rules)))


## The objective panel of a mission without a score (v0.08): objective_rows(), each with its tick or cross after it.
func _draw_rows() -> void:
	var rows := rows_shown()
	if rows.is_empty():
		return
	draw_rect(objective_rect(), UiTheme.COL_PANEL)
	var y := 14.0
	var panel := objective_rect()
	for row: Array in rows:
		var text := String(row[0])
		if row.size() > 2 and float(row[2]) >= 0.0:
			var bar := Rect2(4.0, y - ROW_H + 3.0, panel.size.x - 8.0, ROW_H - 1.0)
			draw_rect(bar, Color(0, 0, 0, 0.45))
			var fill: Color = Color(row[3], 0.9) if row.size() > 3 else Color(UiTheme.COL_GOLD_DARK, 0.9)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(row[2]), bar.size.y)), fill)
		var pad := _row_pad(row)
		if pad > 0.0:
			_draw_step_pips(Vector2(6.0, y - 7.0))
		UiTheme.text(self, Vector2(6.0 + pad, y), text, UiTheme.TEXT_S)
		if String(row[1]) != "":
			UiTheme.mark(self, Vector2(6.0 + pad + UiTheme.width(text, UiTheme.TEXT_S) + 5.0, y - 7.0), String(row[1]) == "ok")
		y += ROW_H


## The four step pips at `at` (the Crusade War's collapsed panel): a step done is gold, the step in hand is bright, the rest are dim.
func _draw_step_pips(at: Vector2) -> void:
	var steps: Array = _war().get("steps", [])
	var current := steps.find(false)
	for i in steps.size():
		var col := UiTheme.COL_GOLD if steps[i] else (UiTheme.COL_TEXT if i == current else Color(1.0, 1.0, 1.0, 0.25))
		draw_rect(Rect2(at + Vector2(float(i) * 8.0, 1.0), Vector2(6.0, 6.0)), col)


## The Crusade War's block under the clock: the spirit tug-of-war bar -- our host's half fills from the left in the god's colour, Halcyon's from the
## right in gold, each side's percentage on its end, a lock on Halcyon's while a wave is still to come (CW-P21) -- and under it the gate's pips and
## the two hosts' figures.
func _draw_war(w: float) -> void:
	var war := _war()
	var block := war_block(w)
	if war.is_empty() or not block.has_area():
		return
	draw_rect(block, UiTheme.COL_PANEL)
	var bar := Rect2(block.position + Vector2(roundf((block.size.x - WAR_BAR.x) * 0.5), 3.0), WAR_BAR)
	var half := bar.size.x * 0.5
	draw_rect(bar, Color(0.0, 0.0, 0.0, 0.55))
	draw_rect(Rect2(bar.position, Vector2(half * float(war.ours), bar.size.y)), Color(war.ours_col, 0.95))
	draw_rect(Rect2(Vector2(bar.end.x - half * float(war.theirs), bar.position.y), Vector2(half * float(war.theirs), bar.size.y)), Color(war.theirs_col, 0.95))
	draw_rect(Rect2(bar.position.x + half - 0.5, bar.position.y, 1.0, bar.size.y), Color(0.0, 0.0, 0.0, 0.85))
	var base := bar.end.y - 2.5
	var mine := "%d%%" % ceili(float(war.ours) * 100.0)
	var theirs := "%d%%" % ceili(float(war.theirs) * 100.0)
	var mine_w := UiTheme.width(mine, UiTheme.TEXT_S)
	var theirs_w := UiTheme.width(theirs, UiTheme.TEXT_S)
	draw_rect(Rect2(bar.position, Vector2(mine_w + 5.0, bar.size.y)), Color(0.0, 0.0, 0.0, 0.5))
	UiTheme.text(self, Vector2(bar.position.x + 3.0, base), mine, UiTheme.TEXT_S)
	var lock_w := 9.0 if bool(war.locked) else 0.0
	draw_rect(Rect2(Vector2(bar.end.x - theirs_w - 5.0 - lock_w, bar.position.y), Vector2(theirs_w + 5.0 + lock_w, bar.size.y)), Color(0.0, 0.0, 0.0, 0.5))
	UiTheme.text(self, Vector2(bar.end.x - theirs_w - 2.0, base), theirs, UiTheme.TEXT_S)
	if lock_w > 0.0:
		var lx := bar.end.x - theirs_w - 5.0 - lock_w + 3.0  # a padlock: the shackle over a body
		draw_rect(Rect2(lx + 1.0, bar.position.y + 2.0, 1.0, 3.0), UiTheme.COL_GOLD)
		draw_rect(Rect2(lx + 4.0, bar.position.y + 2.0, 1.0, 3.0), UiTheme.COL_GOLD)
		draw_rect(Rect2(lx + 1.0, bar.position.y + 1.0, 4.0, 1.0), UiTheme.COL_GOLD)
		draw_rect(Rect2(lx, bar.position.y + 5.0, 6.0, 5.0), UiTheme.COL_GOLD)
	# Row two: the gate's blows left, one pip each, and the figures ("39 v 109", ours in the god's colour, theirs in gold).
	var y := bar.end.y + 3.0
	var gate_max := int(war.gate_max)
	for i in gate_max:
		var col := UiTheme.COL_TEXT if i < int(war.gate) else Color(1.0, 1.0, 1.0, 0.22)
		draw_rect(Rect2(bar.position.x + float(i) * (WAR_PIP + WAR_PIP_GAP), y + 3.0, WAR_PIP, WAR_PIP), col)
	var theirs_n := str(war.theirs_n)
	var ours_n := str(war.ours_n)
	var sep := " v "
	var total := UiTheme.width(ours_n + sep + theirs_n, UiTheme.TEXT_S)
	var fx := bar.end.x - total
	UiTheme.text(self, Vector2(fx, y + 9.5), ours_n, UiTheme.TEXT_S, war.ours_col)
	fx += UiTheme.width(ours_n, UiTheme.TEXT_S)
	UiTheme.text(self, Vector2(fx, y + 9.5), sep, UiTheme.TEXT_S, UiTheme.COL_DIM)
	fx += UiTheme.width(sep, UiTheme.TEXT_S)
	UiTheme.text(self, Vector2(fx, y + 9.5), theirs_n, UiTheme.TEXT_S, war.theirs_col)


## The cue (v0.11.1 §1.1): "TAB more" / "TAB less" dim on a plate at the right end of the objective row.
func _draw_cue() -> void:
	var cue := cue_rect()
	if cue.has_area():
		_plate(cue.position, cue_text(), UiTheme.COL_DIM)


## The "?" button: the mission info panel's door, the same plate as the cue, in the gold of a key that does something.
func _draw_info_button() -> void:
	var r := info_button_rect()
	if r.has_area():
		_canvas.draw_rect(r, Color(0, 0, 0, 0.62))
		UiTheme.text(_canvas, r.position + Vector2(3.0, PLATE_H - 3.0), INFO_KEY, UiTheme.TEXT_S, UiTheme.COL_GOLD)


## The how-to-win line (v0.10 M6) on its own dark plate under the objectives, in HINT_COL.
func _draw_hint() -> void:
	var lines := _lines_now()
	if lines.is_empty():
		return
	var plate := hint_rect()
	draw_rect(plate, UiTheme.COL_PANEL)
	var y := plate.position.y + 12.0
	for l in lines:
		UiTheme.text(self, Vector2(6.0, y), l, UiTheme.TEXT_S, HINT_COL)
		y += UiTheme.LINE_S


## The task line (MissionSteps): a gold marker, the step in the text colour and its counter in gold, on a plate under the how-to-win line.
func _draw_task() -> void:
	var text := _task_now()
	if text == "":
		return
	var plate := task_rect()
	draw_rect(plate, UiTheme.COL_PANEL)
	draw_rect(Rect2(plate.position.x + 3.0, plate.position.y + 7.0, 3.0, 3.0), UiTheme.COL_GOLD)
	var at := Vector2(plate.position.x + TASK_PAD + 1.0, plate.position.y + 12.0)
	var cut := _task_cut(text)
	UiTheme.text(self, at, text.substr(0, cut), UiTheme.TEXT_S)
	if cut < text.length():
		UiTheme.text(self, at + Vector2(UiTheme.width(text.substr(0, cut), UiTheme.TEXT_S), 0.0), text.substr(cut), UiTheme.TEXT_S, UiTheme.COL_GOLD)


## Where the counter starts in a task line's text: after the label (the steps' labels never end in a digit: the counter is the last word).
func _task_cut(text: String) -> int:
	var at := text.rfind(" ")
	if at < 0:
		return text.length()
	var last := text.substr(at + 1)
	return at if last.length() > 0 and last[0] >= "0" and last[0] <= "9" else text.length()


## The wishes' rows (v0.11 M1, spec §5.2) on a plate under the how-to-win line: an open box, a tick once granted, a cross and
## the words struck through once failed.
func _draw_wishes() -> void:
	var rows := wish_rows_shown()
	if rows.is_empty():
		return
	var top := wishes_top()
	draw_rect(wishes_rect(), UiTheme.COL_PANEL)
	var y := top + 12.0
	for row: Array in rows:
		var text := String(row[0])
		var state := String(row[1])
		var box := Vector2(6.0, y - 8.0)
		if state == "granted":
			UiTheme.mark(self, box, true)
		elif state == "failed":
			UiTheme.mark(self, box, false)
		elif state == "held":
			_draw_held_mark(box)
		else:
			draw_rect(Rect2(box, Vector2(WISH_BOX - 1.0, WISH_BOX - 1.0)), Wish.COLOR, false, 1.0)
		var col := Wish.COLOR if state == "open" else (UiTheme.COL_GOLD if state == "granted" else (Wish.COLOR if state == "held" else UiTheme.COL_DIM))
		UiTheme.text(self, Vector2(18.0, y), text, UiTheme.TEXT_S, col)
		if state == "held":
			UiTheme.text(self, Vector2(18.0 + UiTheme.width(text, UiTheme.TEXT_S) + 5.0, y), HELD_WORD, UiTheme.TEXT_S, UiTheme.COL_GOLD)
		if state == "failed":
			draw_line(Vector2(18.0, y - 4.0), Vector2(18.0 + UiTheme.width(text, UiTheme.TEXT_S), y - 4.0), UiTheme.COL_DIM, 1.0)
		y += ROW_H


## The plates that wait for play (v0.11.1: not drawn during the intro): the Gaze bar, the strip, the objectives, the how-to-win
## line, the wishes and the status line.
func _draw_play_plates(w: float) -> void:
	_draw_gaze(w)
	_draw_events(w)
	_draw_war(w)
	if _rules.mission.scored:
		_draw_objectives()
	else:
		_draw_rows()
	_draw_cue()
	_draw_info_button()
	_draw_hint()
	_draw_task()
	_draw_wishes()
	_draw_status(w)
	_draw_suspicion()
	_draw_traits()


## The night's Civilization Traits (Civilization Traits §6.2), in draw order; none off the board or below Tier 3.
func _trait_list() -> Array[CivTrait]:
	if _rules == null or _rules.descent == null:
		return []
	return _rules.descent.traits


## One "<name>: <gain> / <cost>" line a trait: the traits plate's and the TAB list's words, as the mission card's detail reads. A trait
## with a note (CivTrait.plate_note(): a Religious Night with no preacher) reads "<name>: <note>".
func traits_plate_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for tr in _trait_list():
		out.append("%s: %s" % [tr.def.name, _trait_words(tr)])
	return out


## What a trait's plate line says after its name: its note, else its gain and cost.
func _trait_words(tr: CivTrait) -> String:
	var note := tr.plate_note()
	return note if note != "" else "%s / %s" % [tr.def.gain, tr.def.cost]


## The night-start plate is up: play has begun, TRAITS_PLATE_SECONDS have not run out, and the night has traits.
func traits_plate_up() -> bool:
	return _played and _traits_left > 0.0 and not _trait_list().is_empty() and not intro and not rite_plate_up()


## The rows a trait list is drawn in, [text, colour]: each trait's name in gold, then its gain and cost (or its note) wrapped to `room`
## (the same words as traits_plate_lines()).
func _trait_rows(room: float) -> Array:
	var rows := []
	for tr in _trait_list():
		rows.append([tr.def.name, UiTheme.COL_GOLD])
		for line in UiTheme.wrap(_trait_words(tr), room, UiTheme.TEXT_S):
			rows.append([line, UiTheme.COL_TEXT])
	return rows


func _trait_rows_wide(rows: Array) -> float:
	var wide := 0.0
	for row: Array in rows:
		wide = maxf(wide, UiTheme.width(String(row[0]), UiTheme.TEXT_S))
	return wide


## The night plate as drawn: centred over the screen's middle column just above the ASCEND row, nudged right of the left stack when
## it would touch it; Rect2() while it is not up.
func traits_plate_rect() -> Rect2:
	if not traits_plate_up():
		return Rect2()
	var rows := _trait_rows(TRAITS_WRAP)
	var size := Vector2(_trait_rows_wide(rows) + 16.0, 8.0 + UiTheme.LINE_S * float(rows.size()))
	var view := _view()
	var top := _bottom(ASCEND_TOP, ASCEND_SIZE.y) - 4.0 - size.y
	var r := Rect2(roundf((view.x - size.x) * 0.5), top, size.x, size.y)
	var stack := stack_rect()
	if stack.has_area() and r.intersects(stack):
		r.position.x = stack.end.x + 4.0
	return r


## The TAB list's rectangle (details on, the night has traits): right-aligned, under the status plate, the gauge and the strip.
func traits_panel_rect() -> Rect2:
	if not details or _trait_list().is_empty() or _rules == null or _rules.mission == null or intro or rite_plate_up():
		return Rect2()
	var rows := _trait_rows(TRAITS_PANEL_WRAP)
	var size := Vector2(_trait_rows_wide(rows) + 12.0, 8.0 + UiTheme.LINE_S * float(rows.size()))
	var view := _view()
	var top := status_rect().end.y + 4.0
	var gauge := suspicion_plate()
	if gauge.has_area():
		top = maxf(top, gauge.end.y + 4.0)
	var r := Rect2(view.x - 2.0 - size.x, top, size.x, size.y)
	var strip := events_rect(view.x)
	if strip.has_area() and r.intersects(strip):
		r.position.y = strip.end.y + 4.0
	return r


func _draw_trait_rows(r: Rect2, rows: Array) -> void:
	draw_rect(r, UiTheme.COL_PANEL)
	var y := r.position.y + 12.0
	for row: Array in rows:
		UiTheme.text(self, Vector2(r.position.x + 6.0, y), String(row[0]), UiTheme.TEXT_S, row[1])
		y += UiTheme.LINE_S


func _draw_traits() -> void:
	var plate := traits_plate_rect()
	if plate.has_area():
		draw_rect(plate, Color(0.03, 0.03, 0.05, 0.78))
		var y := plate.position.y + 12.0
		for row: Array in _trait_rows(TRAITS_WRAP):
			UiTheme.text(self, Vector2(plate.position.x + 8.0, y), String(row[0]), UiTheme.TEXT_S, row[1])
			y += UiTheme.LINE_S
	var panel := traits_panel_rect()
	if panel.has_area():
		_draw_trait_rows(panel, _trait_rows(TRAITS_PANEL_WRAP))


## What the prayers plate says about the trait wishes that fell back (Descent.notes): the wishes a trait night could not hear as drawn, one line each.
func prayer_notes() -> PackedStringArray:
	if _rules == null or _rules.descent == null:
		return PackedStringArray()
	return _rules.descent.notes


## One wish's row on the prayers plate (Wish Rework §10): "Title (Type): text (+N)" for a mission's wish, "Text (Type)" for an ordinary or
## a trait one, whose `row` is the HUD's own words ("text (Trait) (+N)"): the type goes before its believers. No text names a power.
func prayer_text(w: Wish, row: String) -> String:
	if w.def == null:
		return row
	if w.def.title != "":
		return "%s (%s): %s (+%d)" % [w.def.title, w.def.type_name(), w.def.text, w.reward]
	return "%s%s (%s) (+%d)" % [w.def.text, w.trait_tag(), w.def.type_name(), w.reward]


## The prayers plate's lines as [text, colour]: each wish, then what to do for it (dim), then the night's notes (dim); none with no wish heard.
func prayer_lines() -> Array[Array]:
	var lines: Array[Array] = []
	var rows := wish_rows()
	if rows.is_empty():
		return lines
	var hows := wish_hows()
	var wishes := _rules.descent.wishes
	for r in rows.size():
		lines.append([prayer_text(wishes[r], String((rows[r] as Array)[0])) if r < wishes.size() else String((rows[r] as Array)[0]), UiTheme.COL_TEXT])
		var how := String(hows[r]) if r < hows.size() else ""
		if how != "":
			lines.append([how, UiTheme.COL_DIM])
	for note in prayer_notes():
		lines.append([note, UiTheme.COL_DIM])
	return lines


## The town prays (v0.11 M1, spec §5.1): during the night's first intro, a plate in the middle of the screen with
## PRAYERS_TITLE over the wishes heard; none when no wish was.
func _draw_prayers(w: float) -> void:
	if not praying:
		return
	var lines := prayer_lines()
	if lines.is_empty():
		return
	var wide := UiTheme.width(PRAYERS_TITLE, UiTheme.TEXT_S)
	for line: Array in lines:
		wide = maxf(wide, UiTheme.width(String(line[0]), UiTheme.TEXT_S))
	var top := _middle(PRAYERS_TOP, 22.0 + UiTheme.LINE_S * float(lines.size()))
	draw_rect(Rect2(roundf((w - wide) * 0.5) - 8.0, top, wide + 16.0, 22.0 + UiTheme.LINE_S * float(lines.size())),
		Color(0.03, 0.03, 0.05, 0.78))
	UiTheme.text(self, Vector2(roundf((w - UiTheme.width(PRAYERS_TITLE, UiTheme.TEXT_S)) * 0.5), top + 14.0),
		PRAYERS_TITLE, UiTheme.TEXT_S, Wish.COLOR)
	var y := top + 16.0 + UiTheme.LINE_S
	for line: Array in lines:
		var text := String(line[0])
		UiTheme.text(self, Vector2(roundf((w - UiTheme.width(text, UiTheme.TEXT_S)) * 0.5), y), text, UiTheme.TEXT_S, line[1])
		y += UiTheme.LINE_S


## The ASCEND plate (v0.11 M1, spec §6): a gold-framed button above the slots, its key on a plate beside the word.
func _draw_ascend() -> void:
	if not ascend_shown():
		return
	var r := ascend_rect()
	draw_rect(r, Color(0.12, 0.1, 0.04, 0.92))
	UiTheme.frame(self, r, true)
	var word_w := UiTheme.width(ASCEND_TEXT, UiTheme.TEXT_L)
	var x := roundf(r.get_center().x - (word_w + 6.0 + plate_size(ASCEND_KEY).x) * 0.5)
	UiTheme.text(self, Vector2(x, r.position.y + 21.0), ASCEND_TEXT, UiTheme.TEXT_L, UiTheme.COL_GOLD)
	_plate(Vector2(x + word_w + 6.0, r.position.y + roundf((r.size.y - PLATE_H) * 0.5)), ASCEND_KEY, UiTheme.COL_TEXT)


## The hollow tick of a held wish (Wish Rework §6.1): a tick in outline, in Wish blue, where a granted wish's solid tick sits.
func _draw_held_mark(box: Vector2) -> void:
	var pts := PackedVector2Array([box + Vector2(0.0, 4.0), box + Vector2(2.5, 7.0), box + Vector2(7.0, 0.5)])
	draw_polyline(pts, Wish.COLOR, 1.0)
	draw_polyline(PackedVector2Array([box + Vector2(0.0, 3.0), box + Vector2(2.5, 6.0), box + Vector2(7.0, -0.5)]), Wish.COLOR, 1.0)


## The ascent's light (v0.11 M1, spec §6): a pale gold column over its ground point, growing to the top of the screen over
## the first half of RISE_SECONDS and fading over all of it, three widths brightening to its core.
func _draw_rise() -> void:
	if not rising():
		return
	var xf := _world_xf()
	var foot := (xf * Iso.ground_to_screen(_rise_at)).round()
	var k := clampf(_rise_age / RISE_SECONDS, 0.0, 1.0)
	var top := lerpf(foot.y, 0.0, minf(k * 2.0, 1.0))
	for i in 3:
		var half := (9.0 - float(i) * 3.0) * (1.0 - k * 0.5) * _rise_scale
		var col := RISE_COL
		col.a = (0.16 + 0.18 * float(i)) * (1.0 - k)
		draw_rect(Rect2(foot.x - half, top, half * 2.0, maxf(foot.y - top, 1.0)), col)


## An arrow at the screen's edge (v0.10 M6's tags): `col` on a dark disc ringed in `ring`, its tip at
## `at`, pointing along `dir`. On a dark disc, so it stands out from the town's warm roofs and stalls.
func _draw_arrow(at: Vector2, dir: Vector2, col: Color, ring: Color) -> void:
	paint_arrow(_canvas, at, dir, col, ring)


## The arrow's triangle, its tip at `at`, pointing along `dir`: the one shape the HUD and the legend (LegendPanel) share.
static func arrow_shape(at: Vector2, dir: Vector2) -> PackedVector2Array:
	var side := Vector2(-dir.y, dir.x)
	return PackedVector2Array([at, at - dir * 10.0 + side * 6.0, at - dir * 10.0 - side * 6.0])


## _draw_arrow()'s drawing on any canvas (the legend draws the same arrow).
static func paint_arrow(on: CanvasItem, at: Vector2, dir: Vector2, col: Color, ring: Color) -> void:
	on.draw_circle(at - dir * 5.0, 10.0, MARK_EDGE)
	on.draw_arc(at - dir * 5.0, 10.0, 0.0, TAU, 24, ring, 1.0)
	var arrow := arrow_shape(at, dir)
	on.draw_colored_polygon(arrow, col)
	arrow.append(arrow[0])
	on.draw_polyline(arrow, MARK_EDGE, 1.0)


## The status line's right edge: the area's, STATUS_MARGIN in.
func status_right() -> float:
	return _view().x - STATUS_MARGIN


## The status segments that fit between the clock's plate and the right margin: all of them, else the first ones dropped (the alarm stage, the last, is the one that warns).
func status_fit() -> Array:
	var segs := status_segments()
	var gap := UiTheme.width("   ", UiTheme.TEXT_S)
	var room := status_right() - (clock_rect(_view().x).end.x + 4.0 if clock_shown() else 0.0) - 8.0
	while segs.size() > 1 and _status_width(segs, gap) > room:
		segs.pop_front()
	return segs


func _status_width(segs: Array, gap: float) -> float:
	var total := gap * float(segs.size() - 1)
	for seg: Array in segs:
		total += UiTheme.width(String(seg[0]), UiTheme.TEXT_S)
	return total


## The status line's plate (4 in on each side of its words), top right.
func status_rect() -> Rect2:
	if _rules == null or _crowd == null:
		return Rect2()
	var total := _status_width(status_fit(), UiTheme.width("   ", UiTheme.TEXT_S))
	return Rect2(status_right() - total - 4.0, 2.0, total + 8.0, 16.0)


func _draw_status(_w: float) -> void:
	var gap := UiTheme.width("   ", UiTheme.TEXT_S)
	var plate := status_rect()
	draw_rect(plate, UiTheme.COL_PANEL)
	var x := plate.position.x + 4.0
	for seg: Array in status_fit():
		UiTheme.text(self, Vector2(x, 14.0), String(seg[0]), UiTheme.TEXT_S, seg[1])
		x += UiTheme.width(String(seg[0]), UiTheme.TEXT_S) + gap


## Is the town's suspicion on the HUD: it has risen, or the town knows.
func suspicion_shown() -> bool:
	return _crowd != null and _crowd.suspicion != null and (_crowd.suspicion.value > 0.0 or _crowd.suspicion.known)


## What the gauge says: Calm, Uneasy (from UNEASY_AT), A GOD! (the town knows), or Settling while the value falls (Suspicion Calm).
func suspicion_word() -> String:
	if _crowd.suspicion.falling():
		return SUSPICION_WORDS[3]
	match _crowd.suspicion.state():
		&"known":
			return SUSPICION_WORDS[2]
		&"uneasy":
			return SUSPICION_WORDS[1]
	return SUSPICION_WORDS[0]


## The gauge's colour: dim while calm, gold when uneasy, red when the town knows.
func suspicion_color() -> Color:
	match _crowd.suspicion.state():
		&"known":
			return UiTheme.COL_BAD
		&"uneasy":
			return UiTheme.COL_GOLD
	return UiTheme.COL_DIM


## The gauge's plate, Rect2() while it is not shown: left of the status plate when the clock (and its Lantern badge) leave room there, else
## directly under the status plate (TAB expanded, 640 x 360).
func suspicion_plate() -> Rect2:
	if not suspicion_shown():
		return Rect2()
	var words := 0.0
	for word: String in SUSPICION_WORDS:
		words = maxf(words, UiTheme.width(word, UiTheme.TEXT_S))
	var box := Vector2(SUSPICION_BAR.x + words + 12.0, PLATE_H)
	var status := status_rect()
	var right := status.position.x if status.has_area() else status_right()
	var x := right - 4.0 - box.x
	if x >= clock_reach(_view().x).end.x + 4.0:
		return Rect2(x, 2.0 + roundf((status.size.y - box.y) * 0.5), box.x, box.y)
	return Rect2((status.end.x if status.has_area() else status_right()) - box.x, status.end.y + 2.0, box.x, box.y)


## The gauge's bar inside its plate (design units), Rect2() while it is not shown.
func suspicion_rect() -> Rect2:
	var plate := suspicion_plate()
	if not plate.has_area():
		return Rect2()
	return Rect2(plate.position + Vector2(4.0, 3.5), SUSPICION_BAR)


## The gauge as drawn: the plate, the bar filled to the value with a tick at UNEASY_AT, and the word beside it.
func _draw_suspicion() -> void:
	var plate := suspicion_plate()
	if not plate.has_area():
		return
	var bar := suspicion_rect()
	var s := _crowd.suspicion
	var col := suspicion_color()
	draw_rect(plate, UiTheme.COL_PANEL)
	draw_rect(bar, Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * clampf(s.value / Suspicion.KNOWN_AT, 0.0, 1.0)), bar.size.y)), col)
	var tick := bar.position.x + roundf(bar.size.x * Suspicion.UNEASY_AT / Suspicion.KNOWN_AT)
	draw_line(Vector2(tick, bar.position.y - 1.0), Vector2(tick, bar.end.y + 1.0), UiTheme.COL_TEXT, 1.0)
	if s.falling():  # Suspicion Calm: a small down arrow at the fill's end while the town settles
		var x := bar.position.x + roundf(bar.size.x * clampf(s.value / Suspicion.KNOWN_AT, 0.0, 1.0))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 2.0, bar.position.y - 3.0), Vector2(x + 2.0, bar.position.y - 3.0),
			Vector2(x, bar.position.y - 0.5)]), UiTheme.COL_TEXT)
	UiTheme.text(self, Vector2(bar.end.x + 4.0, plate.position.y + PLATE_H - 3.0), suspicion_word(), UiTheme.TEXT_S,
		UiTheme.COL_BAD_TEXT if s.known else col)


## The bar of the banner on screen, Rect2() for none: what tag labels keep clear of while it is up.
func banner_rect(w: float) -> Rect2:
	if _banners.is_empty():
		return Rect2()
	var text := String(_banners[0][0])
	var text_w := UiTheme.width(text, banner_size(text, w))
	return Rect2(roundf((w - text_w) * 0.5) - 8.0, BANNER_TOP, text_w + 16.0, BANNER_H)


## Cael's plate on screen, Rect2() for none.
func subtitle_rect(w: float) -> Rect2:
	if _subtitles.is_empty():
		return Rect2()
	var text := String(_subtitles[0][0])
	return Rect2(roundf((w - subtitle_width(text)) * 0.5) - 6.0, SUBTITLE_TOP, subtitle_width(text) + 12.0, SUBTITLE_H)


## The clock's plate (22 u digits on a dark plate), Rect2() when the night has no clock.
func clock_rect(w: float) -> Rect2:
	if _rules == null or not clock_shown():
		return Rect2()
	var wide := UiTheme.number_width(UiTheme.clock(_rules.time_left))
	return Rect2(roundf((w - wide) * 0.5) - 7.0, 2.0, wide + 14.0, CLOCK_PLATE_H)


## The clock's plate with the room its Lantern mark (left) and badge (right) take, Rect2() when the night has no clock: what the gauge keeps clear of.
func clock_reach(w: float) -> Rect2:
	var plate := clock_rect(w)
	if not plate.has_area():
		return plate
	if clock_badge() == "":
		return plate
	return Rect2(plate.position.x - 12.0, plate.position.y, plate.size.x + 12.0 + CLOCK_BADGE_ROOM, plate.size.y)


## The plates drawn over the map that no tag label may sit under: the clock, the status line, the gauge, the banner's bar and Cael's plate (the
## last two only while up; the tags are laid out again every frame).
func overlay_rects() -> Array[Rect2]:
	var t__ := BPFhud.begin()
	var r__: Array[Rect2] = overlay_rects__hud()
	BPFhud.add(&"f:hud.overlay_rects", t__)
	BPFhud.count(&"nf:hud.overlay_rects")
	return r__


func overlay_rects__hud() -> Array[Rect2]:
	var w := _view().x
	var out: Array[Rect2] = []
	var playing := not intro and not rite_plate_up()  # the status line is a play plate: not drawn in the intro or under a rite's win plate
	for r: Rect2 in [clock_rect(w), war_block(w) if playing else Rect2(), status_rect() if playing else Rect2(), suspicion_plate() if playing else Rect2(), banner_rect(w), subtitle_rect(w)]:
		if r.has_area():
			out.append(r)
	return out


## Every plate and shown tag on screen, for what must keep off them all (TalkLayer).
func plates() -> Array[Rect2]:
	var out := fixed_plates()
	out.append_array(tag_plates())
	return out


## The HUD's own: overlay_rects(), the events strip, the slot bar, the left stack, the Gaze bar and the "?" button; empty ones left
## out. Dear to measure (words are wrapped), and they change seldom.
func fixed_plates() -> Array[Rect2]:
	# What several of them are measured from (the rows, the line, the strip) is taken once here, as advance() takes it.
	var mine := _frame_rows == null and _rules != null and _rules.mission != null
	if mine:
		_frame_rows = objective_rows()
		_frame_wishes = _build_wish_rows()
		_frame_hint = hint_text()
		_frame_task = task_text()
		_frame_lines = hint_lines(String(_frame_hint)) if hint_shown() else PackedStringArray()
		_frame_events = events_rect(_view().x)
	var all := overlay_rects()
	all.append_array([events_rect(_view().x), slots_rect(), stack_rect(), gaze_rect(), info_button_rect()])
	if mine:
		_frame_rows = null
		_frame_wishes = null
		_frame_hint = null
		_frame_lines = null
		_frame_task = null
		_frame_events = null
	var out: Array[Rect2] = []
	for r in all:
		if r.has_area():
			out.append(r)
	return out


## The last layout's entry for `who`'s own tag; {} when he has none.
func tag_of(who: Object) -> Dictionary:
	for e: Dictionary in _layout:
		var t: MapTag = e.tag
		if who != null and is_instance_valid(t.who) and t.who == who:
			return e
	return {}


## The last layout's entry for a place's tag within 0.1 units of `ground`; {} when there is none.
func tag_at(ground: Vector2) -> Dictionary:
	for e: Dictionary in _layout:
		var t: MapTag = e.tag
		if t.who == null and t.at.distance_to(ground) <= 0.1:
			return e
	return {}


## A layout's entry as it stands under the camera `xf`: the layout is made when the HUD draws, so it is a frame old for
## what thinks before that. A tag on the map is moved, its diamond and its label together.
static func tag_now(e: Dictionary, xf: Transform2D) -> Dictionary:
	if e.is_empty() or String(e.mode) != "map":
		return e
	var t: MapTag = e.tag
	var moved: Vector2 = tag_point(t, xf) - (e.c as Vector2)
	if moved == Vector2.ZERO:
		return e
	var out := e.duplicate()
	out.c = (e.c as Vector2) + moved
	out.label = Rect2((e.label as Rect2).position + moved, (e.label as Rect2).size)
	return out


## Each tag's label and diamond (or edge arrow) as last laid out: cheap, and they follow their people every frame.
## With `now`, the camera's transform, those on the map are where they stand under it (tag_now()).
func tag_plates(now: Variant = null) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for e: Dictionary in _layout:
		if now != null:
			e = tag_now(e, now)
		var t: MapTag = e.tag
		if bool(e.show):
			out.append(e.label)
		if String(e.mode) == "map":
			out.append(Rect2((e.c as Vector2) - Vector2.ONE * t.size, Vector2.ONE * t.size * 2.0))
		elif String(e.mode) == "arrow":
			var disc: Vector2 = (e.arrow as Vector2) - (e.dir as Vector2) * 5.0
			out.append(Rect2(disc - Vector2.ONE * ARROW_PAD, Vector2.ONE * ARROW_PAD * 2.0))
	return out


## A banner's text size on a screen `w` wide: 22 u, or 11 u for a line that would not fit the screen at 22.
static func banner_size(text: String, w: float) -> int:
	return UiTheme.TEXT_L if UiTheme.width(text, UiTheme.TEXT_L) + 16.0 <= w - 8.0 else UiTheme.TEXT_S


func _draw_banners(w: float) -> void:
	if _banners.is_empty():
		return
	var text := String(_banners[0][0])
	var age := float(_banners[0][1])
	var fade := clampf((BANNER_SECONDS - age) / 0.4, 0.0, 1.0)
	var col := UiTheme.COL_GOLD
	col.a = fade
	var size_px := banner_size(text, w)
	var bar := banner_rect(w)
	var x := bar.position.x + 8.0
	# A banner announces something that is happening right now, which means it lands on top of the effect that
	# caused it. On its own bar with a gold edge it stays readable over lightning or a wave.
	draw_rect(bar, Color(0.03, 0.03, 0.05, 0.78 * fade))
	var edge := UiTheme.COL_GOLD_DARK
	edge.a = fade
	draw_rect(bar, edge, false, 1.0)
	UiTheme.text(self, Vector2(x, BANNER_TOP + (21.0 if size_px == UiTheme.TEXT_L else 17.0)), text, size_px, col)


## Cael's line under the banner's bar (v0.10 M5): on a dark plate, his name small in gold, then the line in the body's
## light text; it comes up over 0.2 s and fades over its last 0.4 s, the words' shadows with them (UiTheme.text()'s
## `shadow_a`).
func _draw_subtitle(w: float) -> void:
	if _subtitles.is_empty():
		return
	var text := String(_subtitles[0][0])
	var age := float(_subtitles[0][1])
	var fade := clampf((SUBTITLE_SECONDS - age) / 0.4, 0.0, 1.0) * clampf(age / 0.2, 0.0, 1.0)
	var who := speaker()
	var who_w := UiTheme.width(who, UiTheme.TEXT_S)
	var x := roundf((w - subtitle_width(text)) * 0.5)
	draw_rect(subtitle_rect(w), Color(0.03, 0.03, 0.05, 0.72 * fade))
	var gold := UiTheme.COL_GOLD
	gold.a = fade
	var body := UiTheme.COL_TEXT
	body.a = fade
	UiTheme.text(self, Vector2(x, SUBTITLE_TOP + 12.0), who, UiTheme.TEXT_S, gold, fade)
	UiTheme.text(self, Vector2(x + who_w + SUBTITLE_GAP, SUBTITLE_TOP + 12.0), text, UiTheme.TEXT_S, body, fade)


## The line under a slot's name: the power's cooldown at its level (the picked mode's own when it has one), or "FREE" in Remembrance,
## where casting costs no wait.
func slot_cooldown_text(i: int) -> String:
	if _rules.free_play:
		return "FREE"
	var cd_text := PrepareScreen.cooldown_text(_rules.power(i), _rules.level_of(i))
	if is_picked(i) and _aim.mode().has("cooldown"):
		# The picked mode waits its own cooldown (Will-o'-Wisp's ENTHRALL).
		cd_text = PrepareScreen.cooldown_text({"cooldown": _aim.mode().cooldown})
	return cd_text


## The painted icon for slot `i` at the current scale: the 84 px one when the scale's multiple is even (84 px = 42 u at 2x and 4x), else the 42 px one.
func _slot_icon(i: int) -> Texture2D:
	var small: Texture2D = _slot_icons[i] if i < _slot_icons.size() else null
	var big: Texture2D = _slot_icons_big[i] if i < _slot_icons_big.size() else null
	if UiIcon.multiple(SLOT_SIZE) % 2 == 0 and big != null:
		return big
	return small if small != null else big


func _draw_slots(_w: float) -> void:
	for i in _rules.loadout.size():
		var box := slot_rect(i)
		var icon_box := UiIcon.native_rect(box.position + Vector2(SLOT_SIZE, SLOT_SIZE) * 0.5, SLOT_SIZE)
		var state := slot_state(i)
		var usable := state == "ready"
		draw_rect(box, UiTheme.COL_PANEL)
		if flashing(i):
			var red := UiTheme.COL_BAD
			red.a = _flash[i] / FLASH_SECONDS
			draw_rect(box, red)
		var icon := _slot_icon(i)
		if icon != null:
			draw_texture_rect(icon, icon_box, false, Color.WHITE if usable else Color(0.45, 0.45, 0.5))
		# While the power runs and would take a click as a follow-up order (Rules.can_recast), its card is framed gold.
		var follow := _rules.can_recast(i)
		UiTheme.frame(self, box, is_picked(i) or follow)
		if is_picked(i):
			_draw_modes(box)
		_plate(icon_box.position + Vector2(1.0, 1.0), "%d" % (i + 1), UiTheme.COL_TEXT)
		# The name beside the icon, gold when focused, dim when it cannot be cast: one line or two, its cooldown under it.
		var tx := box.position.x + SLOT_SIZE + 4.0
		var name_col := UiTheme.COL_GOLD if is_picked(i) else UiTheme.COL_TEXT
		var lines := slot_name_lines(i)
		var y := box.position.y + (14.0 if lines.size() <= 1 else 11.0)
		for line in lines:
			UiTheme.text(self, Vector2(tx, y), line, UiTheme.TEXT_S, name_col)
			y += UiTheme.LINE_S
		UiTheme.text(self, Vector2(tx, y), slot_cooldown_text(i), UiTheme.TEXT_S, UiTheme.COL_TEXT)
		if state == "busy":
			# Another power is still playing: a light shade and its seconds left, in gold.
			draw_rect(icon_box, Color(0, 0, 0, 0.35))  # the icon only: the words beside it stay readable
			var wait := "%d" % ceili(_rules.busy_left())
			UiTheme.number(self, icon_box.get_center() + Vector2(-UiTheme.number_width(wait) * 0.5, 8.0), wait, UiTheme.TEXT_L,
				UiTheme.COL_GOLD)
		if state == "cooldown":
			# The cooldown as a shade falling away from the top of the card, its seconds over the icon.
			var left := _rules.cooldown_left(i)
			var frac := clampf(left / maxf(_rules.cooldown_of(i), 0.001), 0.0, 1.0)
			draw_rect(Rect2(icon_box.position, Vector2(icon_box.size.x, SLOT_SIZE * frac)), Color(0, 0, 0, 0.6))
			var secs := "%d" % ceili(left)
			UiTheme.number(self, icon_box.get_center() + Vector2(-UiTheme.number_width(secs) * 0.5, 8.0), secs, UiTheme.TEXT_L,
				UiTheme.COL_GOLD if follow else UiTheme.COL_TEXT)


## A Might night's bar in place of the slot row, with the focused power's modes plate over its tile.
func _draw_bar() -> void:
	var picked := _aim.slot if _aim != null else -1
	bar.draw(self, _view(), picked, _bar_hover(), _flash)
	if picked >= 0:
		_draw_modes(_bar_modes_box(picked))


## The box the focused power's modes plate stands over on a Might night: its tile's column, at the top of what the bar draws (so the plate
## clears the name line, the tabs and the gauge when the bar is open), or the strip's tile when hidden or on another page.
func _bar_modes_box(slot: int) -> Rect2:
	var tile := bar.armed_rect(slot, _view())
	if bar.open and bar.page_of(slot) == bar.page:
		tile.position.y = bar.rect(_view()).position.y
	return tile


## The focused power's modes (Voice of God's commands, Divine Schism's ways to divide) in a row above its slot: the
## picked one gold, with the keys that step through them.
func _draw_modes(box: Rect2) -> void:
	var modes := _aim.modes()
	if modes.is_empty():
		return
	var labels := _modes_labels(modes)
	var x := modes_rect(box).position.x
	var y := box.position.y - PLATE_H - 3.0
	for k in labels.size():
		var col := UiTheme.COL_DIM if k == 0 else (UiTheme.COL_GOLD if k - 1 == _aim.mode_index() else UiTheme.COL_TEXT)
		_plate(Vector2(x, y), labels[k], col)
		x += UiTheme.width(labels[k], UiTheme.TEXT_S) + 6.0


## The labels of a focused power's modes plate: the keys, then each mode's name.
func _modes_labels(modes: Array) -> Array[String]:
	var labels: Array[String] = ["Q/E"]
	for m: Dictionary in modes:
		labels.append(String(m.name))
	return labels


## Where the focused power's modes plate is drawn over its slot `box` (god P3 pre-flight R2: the chain plate steps clear of it); Rect2() when the
## focused power has no modes. `box` defaults to the focused slot's. The right-edge clamp reads _view() (the Control's width), as slot_rect() does for the row
## this plate sits over: the HUD is a full-rect Control, so it is the viewport's width in the game (the clamp this replaced read the viewport directly).
func modes_rect(box := Rect2()) -> Rect2:
	if _aim == null or _rules == null or _aim.slot < 0 or _aim.slot >= _rules.loadout.size():
		return Rect2()
	var modes := _aim.modes()
	if modes.is_empty():
		return Rect2()
	if not box.has_area():
		box = _bar_modes_box(_aim.slot) if bar != null else slot_rect(_aim.slot)
	var total := 0.0
	for l in _modes_labels(modes):
		total += UiTheme.width(l, UiTheme.TEXT_S) + 6.0
	var x := clampf(box.position.x, 2.0, maxf(_view().x - total - 2.0, 2.0))
	return Rect2(x, box.position.y - PLATE_H - 3.0, total, PLATE_H)


## A won rite's plate (MS §5, plan P3-18): the lines (RiteBook.plate_lines()) replace the stack, the strip and the slots until the
## results come.
func show_rite_plate(lines: PackedStringArray) -> void:
	_rite_lines = lines
	queue_redraw()


## The win plate is up.
func rite_plate_up() -> bool:
	return not _rite_lines.is_empty()


## The win plate's rectangle: centred, RITE_PLATE_TOP to RITE_PLATE_TOP + RITE_PLATE_H, as wide as its widest line (the third wraps at RITE_PLATE_WRAP);
## Rect2() while it is not up.
func rite_plate_rect() -> Rect2:
	if not rite_plate_up():
		return Rect2()
	var wide := UiTheme.width(_rite_lines[0], UiTheme.TEXT_L)
	if _rite_lines.size() > 1:
		wide = maxf(wide, UiTheme.width(_rite_lines[1], UiTheme.TEXT_S))
	for l in _rite_rest():
		wide = maxf(wide, UiTheme.width(l, UiTheme.TEXT_S))
	wide = minf(wide + 32.0, _view().x - 8.0)
	return Rect2(roundf((_view().x - wide) * 0.5), _middle(RITE_PLATE_TOP, RITE_PLATE_H), wide, RITE_PLATE_H)


## The plate's third and later lines as drawn: wrapped to RITE_PLATE_WRAP.
func _rite_rest() -> PackedStringArray:
	var out := PackedStringArray()
	for i in range(2, _rite_lines.size()):
		out.append_array(UiTheme.wrap(_rite_lines[i], RITE_PLATE_WRAP, UiTheme.TEXT_S))
	return out


## The win plate drawn: the title in gold, the points, then the stolen gift wrapped, on a gold-framed dark plate (MS §5).
func _draw_rite_plate(w: float) -> void:
	if not rite_plate_up():
		return
	var r := rite_plate_rect()
	draw_rect(r, Color(0.07, 0.055, 0.02, 0.94))
	UiTheme.frame(self, r, true)
	var title := _rite_lines[0]
	UiTheme.text(self, Vector2(roundf((w - UiTheme.width(title, UiTheme.TEXT_L)) * 0.5), r.position.y + 26.0), title, UiTheme.TEXT_L, UiTheme.COL_GOLD)
	var y := r.position.y + 46.0
	if _rite_lines.size() > 1:
		var points := _rite_lines[1]
		UiTheme.text(self, Vector2(roundf((w - UiTheme.width(points, UiTheme.TEXT_S)) * 0.5), y), points, UiTheme.TEXT_S)
		y += 14.0
	for l in _rite_rest():
		UiTheme.text(self, Vector2(roundf((w - UiTheme.width(l, UiTheme.TEXT_S)) * 0.5), y), l, UiTheme.TEXT_S, UiTheme.COL_DIM)
		y += UiTheme.LINE_S


## A short label on a dark plate, `at` being the plate's top-left corner.
func _plate(at: Vector2, label: String, col: Color) -> void:
	_canvas.draw_rect(Rect2(at, plate_size(label)), Color(0, 0, 0, 0.62))
	UiTheme.text(_canvas, at + Vector2(1.0, PLATE_H - 3.0), label, UiTheme.TEXT_S, col)
