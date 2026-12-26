class_name InfoPanel
extends Control
const BPX141 := preload("res://src/core/bench_prof.gd")
## The Mission Info Panel (spec 4, layout C): I or the HUD's "?" opens it over a night, the pause menu's "Mission info" row too. A header (the
## mission's name, its purpose, Goal, Lose in red, and "Now" with the last why-not under it), a row of up to four picture cards (Left/Right
## turn to the next four), and a footer (this night's wishes and the keys). The night waits while it is open (Mission freezes itself, as it
## does for the legend), so this node runs whatever the mission's state and takes I, H, Left, Right and Esc itself. It reads, and changes
## nothing. Pictures are live (InfoShot); the map's tags are not in them, so the panel draws its own ring in the spot's colour.

## Closed: the mission lets the night go (or hands back to the pause menu it came from).
signal closed
## H was pressed: the legend is wanted instead; the mission closes this and opens it.
signal legend_asked
## The footer's "Replay tips" was clicked: the night's tip cards are wanted again (Tips.replay); the mission closes this and asks.
signal replay_asked

## The design frame the panel is laid out in (the legend's), centred in the UI area; the dimmer fills the whole area.
const VIEW := Vector2(640.0, 360.0)
const PANEL := Rect2(10.0, 6.0, 620.0, 348.0)
const LEFT := 26.0
const INNER_W := 588.0
const HEAD_W := 340.0
const NOW_X := 392.0
const NOW_W := 222.0
const CARDS_TOP := 130.0
const CARD_GAP := 8.0
const CARD_W := 141.0
const PIC_H := 105.0
const MIN_PIC_H := 70.0
## The least gap between the header's last line and the card row.
const HEAD_GAP := 4.0
const TEXT_LINES := 5
const FOOT_Y := 318.0
const PER_PAGE := 4
const SHOT_PX := Vector2i(320, 240)
const KEYS := "Left/Right more cards   I or Esc close   the night waits"
const REPLAY := "Replay tips"
const NO_CARDS := "No more to show for this night."

const TARGET := Color("d8b23a")
const WISH := Color("8fb8ff")

## The panel's data (MissionInfo.panel_for) and the night it reads.
var data: Dictionary = {}
var rules: Rules
## Opened from the pause menu: closing goes back to it.
var from_pause := false
## The HUD, for the live Now step, the last why-not and the wishes' rows (null in a test: the step then comes from MissionSteps, no wishes).
var hud: Hud
## The world's viewport the pictures are taken from (WorldView.viewport); null renders nothing.
var world: Viewport
## The town's look (Town.Look, -1 for none): a NIGHT town tints the pictures, which are taken ungraded (the grade is a canvas layer over the world).
var look := -1
## The first card shown (a multiple of PER_PAGE).
var page := 0

var _open := true
var _cards: Array = []
var _shots: Dictionary = {}
var _textures: Dictionary = {}
var _origin := Vector2.ZERO
var _scale := 1.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP  # a click on the panel casts nothing into the town under it
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _enter_tree() -> void:
	if not UiScale.notifier.changed.is_connected(_on_scale):
		UiScale.notifier.changed.connect(_on_scale)


func _exit_tree() -> void:
	if UiScale.notifier.changed.is_connected(_on_scale):
		UiScale.notifier.changed.disconnect(_on_scale)


func _on_scale(_lay: Dictionary) -> void:
	queue_redraw()


## The panel for `panel` (MissionInfo.panel_for) on the night `night_rules`; every card's spot is read now, once (the night waits).
func setup(panel: Dictionary, night_rules: Rules, opened_from_pause: bool) -> InfoPanel:
	data = panel
	rules = night_rules
	from_pause = opened_from_pause
	_cards.clear()
	var i := 0
	for c: Dictionary in panel.get("cards", []):
		_cards.append(_card(i, c))
		i += 1
	return self


func is_open() -> bool:
	return _open


## One card with its spot read live: the framing, and whether (and where) the ring goes. A spot whose people are all gone answers the
## place only (no ring on a dead man); a spot with no people rings its ground point; `{}` has no picture.
func _card(index: int, c: Dictionary) -> Dictionary:
	var out := {"index": index, "title": String(c.get("title", "")), "text": String(c.get("text", "")), "shot": {}, "frame": Rect2(),
		"ring": false, "ring_at": Vector2.ZERO, "ring_r": 1.0, "color": Color.WHITE, "picture": false}
	var key := String(c.get("spot", ""))
	if key == "" or rules == null or rules.director == null:
		return out
	var spot: Dictionary = rules.director.info_spot(key)
	if spot.is_empty():
		return out
	out["color"] = spot.get("color", Color.WHITE)
	var named: Array = spot.get("people", [])
	var live: Array[Vector2] = []
	var last := Vector2.INF
	for p in named:
		if is_instance_valid(p):
			last = p.ground_pos
			if p.is_alive():
				live.append(p.ground_pos)
	if not live.is_empty():
		var lo: Vector2 = live[0]
		var hi: Vector2 = live[0]
		for q in live:
			lo = lo.min(q)
			hi = hi.max(q)
		out["shot"] = {"people": named, "at": (lo + hi) * 0.5}
		out["ring"] = true
		out["ring_at"] = (lo + hi) * 0.5
		out["ring_r"] = maxf(hi.x - lo.x, hi.y - lo.y) * 0.5 + 0.8
	elif not named.is_empty():
		# Everyone it names is dead or gone: the place alone, no ring.
		var where: Vector2 = last if last != Vector2.INF else spot.get("at", Vector2.INF)
		out["shot"] = {"at": where} if where != Vector2.INF else {}
	elif spot.has("at"):
		out["shot"] = {"at": spot["at"]}
		out["ring"] = true
		out["ring_at"] = spot["at"]
		out["ring_r"] = 1.0
	var frame := InfoShot.frame_for(out["shot"])
	out["frame"] = frame
	out["picture"] = frame.has_area()
	if not out["picture"]:
		out["ring"] = false
	return out


## All the cards of the panel, in order, as the panel read them when it opened (a test reads the framing and the rings).
func cards() -> Array:
	return _cards


## The cards on the page now (up to four).
func cards_shown() -> Array:
	return _cards.slice(page, page + PER_PAGE)


func close() -> void:
	if not _open:
		return
	_open = false
	UiSound.play(&"ui_back")
	queue_redraw()
	closed.emit()


## Turn to the next four cards (`step` 1) or the four before (-1); nothing past the first or last.
func turn(step: int) -> void:
	var to := page + step * PER_PAGE
	if to < 0 or to >= _cards.size():
		return
	page = to
	UiSound.play(&"ui_mode")
	_shoot_shown()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _open or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_I, KEY_ESCAPE:
			_handled()  # Esc is the panel's: it must not reach the pause menu it would open
			close()
		KEY_H:
			if not from_pause:  # a night the pause menu holds stays the pause's: no legend over it
				_handled()
				legend_asked.emit()
		KEY_LEFT:
			_handled()
			turn(-1)
		KEY_RIGHT:
			_handled()
			turn(1)


## The footer's "Replay tips" line in the control's own pixels (where a click lands): Rect2() unless tips are on.
func replay_rect() -> Rect2:
	if not Tips.on():
		return Rect2()
	var r := _replay_design()
	var sc := UiScale.frame_scale_for(_area())
	return Rect2(UiScale.frame_offset_for(_area()) + r.position * sc, r.size * sc)


## The same line in the design frame: under the keys, at the panel's right edge.
func _replay_design() -> Rect2:
	var w := UiTheme.width(REPLAY, UiTheme.TEXT_S)
	var y := FOOT_Y + 14.0 + UiTheme.LINE_S
	return Rect2(PANEL.end.x - 14.0 - w, y - UiTheme.LINE_S + 4.0, w, UiTheme.LINE_S)


func _gui_input(event: InputEvent) -> void:
	if _open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
			and replay_rect().grow(3.0).has_point(event.position):
		replay_asked.emit()
	accept_event()


func _handled() -> void:
	var vp := get_viewport()
	if vp != null:
		vp.set_input_as_handled()


func _ready() -> void:
	_shoot_shown()


## Take the shown cards' pictures now, once each (a page is shot when it is first turned to).
func _shoot_shown() -> void:
	if not is_inside_tree():
		return
	for c: Dictionary in cards_shown():
		var i := int(c["index"])
		if _textures.has(i) or not bool(c["picture"]):
			continue
		var shot := InfoShot.new()
		shot.name = "Shot%d" % i
		add_child(shot)
		_shots[i] = shot
		_textures[i] = shot.shoot(c["shot"], world, SHOT_PX)


## The tint a look gives the pictures (final review I3, P13): the night grade's gain and tone as one multiplier, a little lifted for the lamp light the
## real night adds; white for any other look.
static func look_tint(look_value: int) -> Color:
	if look_value != Town.Look.NIGHT:
		return Color.WHITE
	var g := TownLook.grade(Town.Look.NIGHT)
	var tone: Vector3 = (g["gain"] as Vector3) * (g["cool"] as Vector3).lerp(g["warm"] as Vector3, 0.5) * 1.25
	return Color(minf(tone.x, 1.0), minf(tone.y, 1.0), minf(tone.z, 1.0), 1.0)


# --- the page's geometry (design px) ---------------------------------------

## Where a card's picture sits: `slot` 0..3 on the page. `shrink` design px of picture height are given up (a taller header pushes the row down);
## the picture keeps its 4:3 and stays at the card's left edge.
static func picture_rect(slot: int, shrink := 0.0) -> Rect2:
	var h := maxf(PIC_H - shrink, MIN_PIC_H)
	return Rect2(LEFT + float(slot) * (CARD_W + CARD_GAP), CARDS_TOP + shrink_top(shrink), CARD_W * h / PIC_H, h)


## How far the card row moves down for a header `shrink` taller than the room it was laid out in (the pictures get that much shorter).
static func shrink_top(shrink: float) -> float:
	return minf(shrink, PIC_H - MIN_PIC_H)


## The y just under the header's last wrapped line (the purpose up to 3 lines, Goal and Lose up to 2 each), as _draw_header lays it out.
func header_bottom() -> float:
	var y := 46.0
	y += UiTheme.LINE_S * mini(UiTheme.wrap(String(data.get("purpose", "")), HEAD_W, UiTheme.TEXT_S).size(), 3) + 6.0
	for k in ["goal", "lose"]:
		var words := String(data.get(k, ""))
		if words != "":
			var lw := UiTheme.width(("Goal" if k == "goal" else "Lose") + "  ", UiTheme.TEXT_S)
			y += UiTheme.LINE_S * mini(UiTheme.wrap(words, HEAD_W - lw, UiTheme.TEXT_S).size(), 2) + 2.0
	return y


## How much taller the header is than the row's top allows (0 when it fits): the card row moves down by it and the pictures shrink by it.
func header_shrink() -> float:
	return maxf(0.0, header_bottom() + HEAD_GAP - CARDS_TOP)


## A card's picture rectangle on the page now: Rect2() for a card that answers no spot (a text card has no frame).
func card_picture_rect(slot: int) -> Rect2:
	var shown := cards_shown()
	if slot < 0 or slot >= shown.size() or not bool(shown[slot]["picture"]):
		return Rect2()
	return picture_rect(slot, header_shrink())


## A ground point in a card's picture: the frame's centre is the picture's centre.
static func to_picture(ground: Vector2, frame: Rect2, pic: Rect2) -> Vector2:
	var view := InfoShot.view_for(frame)
	return pic.position + (Iso.ground_to_screen(ground) - view.position) * (pic.size.x / view.size.x)


# --- drawing ---------------------------------------------------------------

func _area() -> Vector2:
	return size if size.x > 1.0 and size.y > 1.0 else UiScale.area()


func _draw() -> void:
	var t__ := BPX141.begin()
	_draw__raw()
	BPX141.add(&"d:info_panel", t__)
	BPX141.count(&"nd:info_panel")


func _draw__raw() -> void:
	if not _open or data.is_empty():
		return
	var area := _area()
	draw_rect(Rect2(Vector2.ZERO, area), Color(0.0, 0.0, 0.0, 0.62))
	_origin = UiScale.frame_offset_for(area)
	_scale = UiScale.frame_scale_for(area)
	draw_set_transform(_origin, 0.0, Vector2(_scale, _scale))
	draw_rect(PANEL, Color(0.04, 0.04, 0.06, 0.94))
	UiTheme.frame(self, PANEL.grow(-3.0), true)
	_draw_header()
	_draw_cards()
	_draw_footer()


func _draw_header() -> void:
	UiTheme.text(self, Vector2(LEFT, PANEL.position.y + 25.0), String(data.get("name", "")), UiTheme.TEXT_L, UiTheme.COL_GOLD)
	var y := 46.0
	var purpose := UiTheme.wrap(String(data.get("purpose", "")), HEAD_W, UiTheme.TEXT_S)
	for i in mini(purpose.size(), 3):
		UiTheme.text(self, Vector2(LEFT, y), purpose[i], UiTheme.TEXT_S)
		y += UiTheme.LINE_S
	y += 6.0
	y = _labelled("Goal", String(data.get("goal", "")), y, UiTheme.COL_GOLD, UiTheme.COL_TEXT)
	_labelled("Lose", String(data.get("lose", "")), y, UiTheme.COL_BAD_TEXT, UiTheme.COL_BAD_TEXT)
	# The live step top-right, the last why-not under it.
	var paused := "PAUSED"
	UiTheme.text(self, Vector2(PANEL.end.x - 14.0 - UiTheme.width(paused, UiTheme.TEXT_S), PANEL.position.y + 22.0), paused, UiTheme.TEXT_S, UiTheme.COL_DIM)
	draw_rect(Rect2(NOW_X - 12.0, 36.0, 1.0, 88.0), UiTheme.COL_GOLD_DARK)
	UiTheme.text(self, Vector2(NOW_X, 44.0), "NOW", UiTheme.TEXT_S, UiTheme.COL_DIM)
	var ny := 58.0
	var step := now_text()
	for line in UiTheme.wrap(step, NOW_W, UiTheme.TEXT_S).slice(0, 2):
		UiTheme.text(self, Vector2(NOW_X, ny), line, UiTheme.TEXT_S)
		ny += UiTheme.LINE_S
	var why := why_not_text()
	if why != "":
		ny += 6.0
		for line in UiTheme.wrap(why, NOW_W, UiTheme.TEXT_S).slice(0, 2):
			UiTheme.text(self, Vector2(NOW_X, ny), line, UiTheme.TEXT_S, UiTheme.COL_BAD_TEXT)
			ny += UiTheme.LINE_S


## The step the night is on now (what the HUD's task line says).
func now_text() -> String:
	if hud != null:
		return hud.task_text()
	return MissionSteps.line(rules) if rules != null and rules.mission != null else ""


## The last why-not banner of this night, "" if none fired (cleared when the step moves on).
func why_not_text() -> String:
	return hud.last_why_not if hud != null else ""


## "Goal: words" with the label in `label_col` and the words wrapped under their own start; up to two lines. Returns the next y.
func _labelled(label: String, words: String, y: float, label_col: Color, col: Color) -> float:
	if words == "":
		return y
	var lw := UiTheme.width(label + "  ", UiTheme.TEXT_S)
	UiTheme.text(self, Vector2(LEFT, y), label, UiTheme.TEXT_S, label_col)
	var lines := UiTheme.wrap(words, HEAD_W - lw, UiTheme.TEXT_S)
	for i in mini(lines.size(), 2):
		UiTheme.text(self, Vector2(LEFT + lw, y), lines[i], UiTheme.TEXT_S, col)
		y += UiTheme.LINE_S
	return y + 2.0


func _draw_cards() -> void:
	var shown := cards_shown()
	if shown.is_empty():
		UiTheme.text(self, Vector2(LEFT, CARDS_TOP + 14.0), NO_CARDS, UiTheme.TEXT_S, UiTheme.COL_DIM)
		return
	for slot in shown.size():
		var c: Dictionary = shown[slot]
		var pic := card_picture_rect(slot)
		var x := LEFT + float(slot) * (CARD_W + CARD_GAP)
		var y: float
		var lines_max := TEXT_LINES
		if pic.has_area():
			draw_rect(pic, Color(0.02, 0.02, 0.03, 1.0))
			var tex: Texture2D = _textures.get(int(c["index"]))
			if tex != null:
				draw_texture_rect(tex, pic, false, look_tint(look))
			if bool(c["ring"]):
				_ring(to_picture(c["ring_at"], c["frame"], pic), float(c["ring_r"]), pic, c["frame"], c["color"])
			UiTheme.frame(self, pic.grow(1.0), false)
			y = pic.end.y + 14.0
		else:
			# A text card: no frame, the title and text take the whole card height.
			y = CARDS_TOP + header_shrink() + 12.0
			lines_max = maxi(TEXT_LINES, int((FOOT_Y - 8.0 - y) / UiTheme.LINE_S) - 1)
		var title := String(c["title"])
		if title != "":
			UiTheme.text(self, Vector2(x, y), _clip(title, CARD_W), UiTheme.TEXT_S, UiTheme.COL_GOLD)
			y += UiTheme.LINE_S
		for line in UiTheme.wrap(String(c["text"]), CARD_W, UiTheme.TEXT_S).slice(0, lines_max):
			UiTheme.text(self, Vector2(x, y), line, UiTheme.TEXT_S)
			y += UiTheme.LINE_S


## The ring around a spot: a flattened ellipse (iso ground) of ground radius `r`, in the spot's colour, kept inside the picture.
func _ring(centre: Vector2, r: float, pic: Rect2, frame: Rect2, col: Color) -> void:
	var px := pic.size.x / InfoShot.view_for(frame).size.x
	var rx := Iso.radius_to_screen(r).x * px
	draw_set_transform(_origin + centre * _scale, 0.0, Vector2(_scale, _scale * 0.5))
	draw_arc(Vector2.ZERO, rx, 0.0, TAU, 28, Color(0, 0, 0, 0.7), 3.0)
	draw_arc(Vector2.ZERO, rx, 0.0, TAU, 28, col, 1.5)
	draw_set_transform(_origin, 0.0, Vector2(_scale, _scale))


## `s` cut to one line of `room` px, "..." where it was cut.
static func _clip(s: String, room: float) -> String:
	if UiTheme.width(s, UiTheme.TEXT_S) <= room:
		return s
	var out := s
	while out.length() > 1 and UiTheme.width(out + "...", UiTheme.TEXT_S) > room:
		out = out.substr(0, out.length() - 1)
	return out + "..."


func _draw_footer() -> void:
	draw_rect(Rect2(LEFT, FOOT_Y, INNER_W, 1.0), UiTheme.COL_GOLD_DARK)
	var y := FOOT_Y + 14.0
	var summary := hud.wish_summary() if hud != null else ""
	if summary != "":
		UiTheme.text(self, Vector2(LEFT, y), summary, UiTheme.TEXT_S, WISH)
	var keys := KEYS
	if _cards.size() > PER_PAGE:
		keys = "Cards %d-%d of %d   %s" % [page + 1, mini(page + PER_PAGE, _cards.size()), _cards.size(), KEYS]
	UiTheme.text(self, Vector2(PANEL.end.x - 14.0 - UiTheme.width(keys, UiTheme.TEXT_S), y), keys, UiTheme.TEXT_S, UiTheme.COL_DIM)
	if hud != null:
		var hows: Array[String] = []
		for how: String in hud.wish_hows():
			if how != "":
				hows.append(how)
		if not hows.is_empty():
			var room := INNER_W - (UiTheme.width(REPLAY, UiTheme.TEXT_S) + 16.0 if Tips.on() else 0.0)
			UiTheme.text(self, Vector2(LEFT, y + UiTheme.LINE_S), _clip("To do: " + "  /  ".join(hows), room), UiTheme.TEXT_S, UiTheme.COL_DIM)
	if Tips.on():
		var rr := _replay_design()
		UiTheme.text(self, Vector2(rr.position.x, rr.end.y - 4.0), REPLAY, UiTheme.TEXT_S, UiTheme.COL_GOLD)
