class_name CrusadeDeploy
extends Control
## The crusade's Deploy panel (Crusade War 2 spec 4.1-4.3; CW2-5, CW2-8, CW2-11): up to DEPLOY_SECONDS of intro time after the opening, in which the player
## picks a position (1 2 3) and any works (Q W E: stakes, oil 0-1-2, barricade), sees what each costs, what Halcyon brings and what the host stands to lose,
## and starts the clock with Ready (button, Enter or Space). At 0 the current choice stands. Compact by design: two docks, one on each edge of the 640 x 360
## design frame, so the middle (the field the player is choosing on) stays clear; the ghost rings of the choice are drawn on the field itself (Ghosts).
##
## Mission owns the flow: it feeds step(delta) while the night is not frozen (so the pause menu holds the countdown), hands key and mouse events to
## handle(), applies `changed` to the director and shows the director's ghosts. Nothing here reads a node but its own state.
##
## Options (CrusadeDeploy.options_for(def); the director's deploy_options() answers with it): {town, town_name, level, tools: [{brings, answer}], host,
## veterans, vet_cap, fallen_cost, believers (-1: unknown), trophies, faith (-1: free), seconds, default {at, works}, commander (a WarCommander id),
## commander_name ("" in a dev run), commander_title ("the Zealot"), commander_tell (what he does, a sentence)}.

## The panel's choice moved (a position, or a work count): Mission applies it to the director.
signal changed(d: Dictionary)
## The deploy is over, by Ready or by the countdown: the choice that stands. (Not `ready`: Node has a signal of that name.)
signal deployed(d: Dictionary)

const DEPLOY_SECONDS := 20.0
const VIEW := Vector2(640.0, 360.0)
const EDGE := 4.0
const PAD := 5.0
## Each dock is at most 22% of the screen's width (140.8 of 640); the middle 360 stays clear for the field.
const LEFT_W := 140.0
const RIGHT_W := 140.0
const LINE := 12.0
const ROW := 15.0
const ASCENT := 9.0
const ARROW_LEN := 7.0
const KEYS_POS := [KEY_1, KEY_2, KEY_3]
const KEYS_WORK := {KEY_Q: "stakes", KEY_W: "oil", KEY_E: "barricade"}
const WORK_KEYS := {"stakes": "Q", "oil": "W", "barricade": "E"}
const KEYS_LINE := "1-3 place  Q W E works"
const NOTHING_NEW := "Nothing new."
## The short lines the docks show (verbs only, one line each): what a position gives and costs, what a work does, what answers a tool.
const SHORT := {
	"gate": {"name": "THE GATE", "gives": "Wall at your back.", "costs": "Late first fight."},
	"ford": {"name": "THE FORD", "gives": "Slow, weak in water.", "costs": "Tower lands free.", "warns": "Archers stay on wall."},
	"hill": {"name": "THE HILL", "gives": "Slow, weak uphill.", "costs": "Road to gate is open.", "warns": "Archers stay on wall."},
}
const WORK_SHORT := {"stakes": "Slow foes, hurt riders.", "oil": "Light it with fire.", "barricade": "Halts engines a while."}
const TOOL_SHORT := {"tower": "Burn or break it.", "catapult": "Break it or its crew.", "riders": "Stakes blunt them."}
const NEUTRAL := Color(0.04, 0.04, 0.06, 0.78)
const ROW_ON := Color(0.85, 0.7, 0.23, 0.22)
const ROW_HOVER := Color(1.0, 1.0, 1.0, 0.08)

var options := {}

var _at := "gate"
var _works := {"stakes": 0, "oil": 0, "barricade": 0}
var _left := DEPLOY_SECONDS
var _held := false
var _done := false
var _focus := "stakes"
var _hover := ""
var _items: Array[Dictionary] = []
var _hits: Array[Dictionary] = []
var _texts := PackedStringArray()
var _origin := Vector2.ZERO
var _scale := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS  # a click off the docks reaches the field (the camera pans there), and casts nothing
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


## What the panel offers for the crusade `def` (MissionDef.muster, .trophies, .works_faith, .deploy_last), `believers` the town's people now (-1 unknown).
static func options_for(def: MissionDef, believers := -1) -> Dictionary:
	var m: CrusadeMuster = def.muster
	var town := m.town if m != null and m.town != "" else "aldermere"
	var tools: Array = []
	if m != null:
		for tool: String in m.tools:
			var w := CrusadeBook.tool_words(tool)
			if not w.is_empty():
				tools.append({"brings": String(w.brings), "answer": String(w.answer), "short": String(TOOL_SHORT.get(tool, w.answer))})
	var lead := m.commander if m != null else WarCommander.MARSHAL
	var named: Array = []  # CW3 Task 8: the named veterans, highest rank first as they stand in the front rank's centre
	if m != null:
		var words := m.named_words()
		for i in m.named.size():
			var v: Dictionary = m.named[i]
			named.append({"name": words[i] if i < words.size() else "", "rank": CrusadeBook.rank_of(v), "kills": int(v.get("kills", 0)), "battles": int(v.get("battles", 0))})
		named.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.rank) > int(b.rank))
	return {"named": named, "town": town, "town_name": Conquest.town_name(town), "level": m.level if m != null else 1, "tools": tools,
		"commander": lead, "commander_name": m.commander_name if m != null else "", "commander_title": String(WarCommander.words(lead).title),
		"commander_tell": String(WarCommander.words(lead).tell),
		"host": m.host if m != null else 0, "veterans": m.veterans if m != null else 0,
		"vet_cap": CrusadeMuster.veteran_cap(town, believers) if m != null else 0, "fallen_cost": Conquest.FALLEN_COST, "believers": believers,
		"trophies": def.trophies, "faith": def.works_faith, "seconds": DEPLOY_SECONDS,
		"default": WarDeploy.valid(def.deploy_last) if not def.deploy_last.is_empty() else WarDeploy.DEFAULT.duplicate(true)}


## The ghosts of `choice` on `field` (what Mission draws under the panel), and nothing else: one band per row of our blocks at the chosen position
## (kind "row": from `a` to `b`), one dashed arrow for the foe's approach ("arrow": from `a` to the tip `b`), and each bought work as a small icon
## ("stakes" and "barricade": `a` to `b`; "pot": `at`).
static func ghosts_for(field: WarField, choice: Dictionary) -> Array:
	var d := WarDeploy.valid(choice)
	var out: Array = []
	var a := WarDeploy.anchors(field, d.at)
	var side := WarDeploy.side_of(a.facing)
	for row: String in ["line", "brawlers"]:
		var centre: Vector2 = a.line if row == "line" else a[row]
		var span := float(a.line_span) if row == "line" else float(a["%s_span" % row])
		out.append({"kind": "row", "a": centre - side * span, "b": centre + side * span, "label": row})
	# CW3-16: the archers' band lies along the wall walk (WarWallWalk), at every position
	out.append({"kind": "row", "a": Vector2(WarWallWalk.FRONT_X, -WarWallWalk.Y_LAST), "b": Vector2(WarWallWalk.FRONT_X, WarWallWalk.Y_LAST), "label": "archers"})
	var tip: Vector2 = a.line + a.facing * (WarDeploy.HOST_STANDS_SHORT + 0.8)
	out.append({"kind": "arrow", "a": tip + a.facing * ARROW_LEN, "b": tip, "label": "host"})
	var spots := WarDeploy.work_spots(field, d.at)
	if int(d.works.get("stakes", 0)) > 0:
		var s: PackedVector2Array = spots.stakes
		out.append({"kind": "stakes", "a": s[0], "b": s[1], "label": "stakes"})
	if int(d.works.get("barricade", 0)) > 0:
		var b: PackedVector2Array = spots.barricade
		out.append({"kind": "barricade", "a": b[0], "b": b[1], "label": "barricade"})
	var pots: Array = spots.oil
	for i in mini(int(d.works.get("oil", 0)), pots.size()):
		out.append({"kind": "pot", "at": pots[i], "label": "oil"})
	return out


## The camera's view of a ghost list: the ground point at the middle of everything it draws, and its size in world px (the iso projection), so a deploy
## can frame the whole position inside the clear middle between the docks. {} for an empty list.
static func view_of(ghosts: Array) -> Dictionary:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	var ground_lo := Vector2(INF, INF)
	var ground_hi := Vector2(-INF, -INF)
	for g: Dictionary in ghosts:
		var pts: Array = []
		for k in ["a", "b", "at"]:
			if g.has(k):
				pts.append(g[k])
		for p: Vector2 in pts:
			var sp := Iso.ground_to_screen(p)
			lo = lo.min(sp)
			hi = hi.max(sp)
			ground_lo = ground_lo.min(p)
			ground_hi = ground_hi.max(p)
	if lo.x == INF:
		return {}
	return {"at": Iso.screen_to_ground((lo + hi) * 0.5), "size": hi - lo}


func setup(opts: Dictionary) -> CrusadeDeploy:
	options = opts
	_left = float(opts.get("seconds", DEPLOY_SECONDS))
	_done = false
	_held = false
	_works = {"stakes": 0, "oil": 0, "barricade": 0}
	var start: Dictionary = WarDeploy.valid(opts.get("default", WarDeploy.DEFAULT))
	_at = start.at
	for work: String in ["stakes", "oil", "barricade"]:  # a purse smaller than last time's works keeps the first the Faith reaches
		for _i in int(start.works.get(work, 0)):
			if _can_add(work):
				_works[work] = int(_works[work]) + 1
	_dirty()
	return self


## The choice now, as WarDeploy.valid() keeps it.
func choice() -> Dictionary:
	return WarDeploy.valid({"at": _at, "works": _works})


func price() -> int:
	return WarDeploy.price(choice())


## The Faith the purse holds (-1: free, a run with no god slot).
func faith() -> int:
	return int(options.get("faith", -1))


## Whether one more of `work` can be had: under its most, and (unless free) inside the purse.
func _can_add(work: String) -> bool:
	if int(_works[work]) >= int(WarDeploy.WORKS[work].most):
		return false
	return faith() < 0 or price() + int(WarDeploy.WORKS[work].faith) <= faith()


## Whether `work` is shown greyed: none bought and none could be.
func affordable(work: String) -> bool:
	return int(_works[work]) > 0 or _can_add(work)


func seconds_left() -> float:
	return _left


func is_done() -> bool:
	return _done


func at() -> String:
	return _at


## Holds the countdown (the pause menu is up) or lets it run.
func hold(on: bool) -> void:
	_held = on


func is_held() -> bool:
	return _held


## The countdown runs `delta` seconds (Mission feeds it while the night is not frozen); at 0 the choice stands.
func step(delta: float) -> void:
	if _done or _held:
		return
	_left = maxf(0.0, _left - delta)
	_dirty()
	if _left <= 0.0:
		_finish()


## Ready: the clock starts with the choice as it is.
func press_ready() -> void:
	if not _done:
		_finish()


func _finish() -> void:
	_done = true
	UiSound.play(&"ui_ready")
	deployed.emit(choice())


func pick_position(at_id: String) -> void:
	if _done or not WarDeploy.AT.has(at_id) or at_id == _at:
		return
	_at = at_id
	UiSound.play(&"ui_mode")
	_changed()


## One step of `work`: stakes and barricade switch on and off, oil goes 0-1-2 and back to 0; a step the purse cannot reach is skipped (a work that
## cannot be had at all does nothing).
func press_work(work: String) -> void:
	if _done or not _works.has(work):
		return
	_focus = work
	var most := int(WarDeploy.WORKS[work].most)
	var n := int(_works[work])
	if n < most and _can_add(work):
		_works[work] = n + 1
	elif n > 0:
		_works[work] = 0
	else:
		UiSound.play(&"ui_back")
		_dirty()
		return
	UiSound.play(&"ui_click")
	_changed()


func _changed() -> void:
	_dirty()
	changed.emit(choice())


## Keys and clicks. True when the event was the panel's (Mission then marks it handled).
func handle(event: InputEvent) -> bool:
	if _done:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var code: int = event.physical_keycode
		var i := KEYS_POS.find(code)
		if i >= 0:
			pick_position(WarDeploy.AT[i])
			return true
		if KEYS_WORK.has(code):
			press_work(KEYS_WORK[code])
			return true
		if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			press_ready()
			return true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var act := _act_at(_design_of(event.position))
		if act != "":
			_act(act)
			return true
	return false


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var over := _act_at(_design_of(event.position))
		if over != _hover:
			_hover = over
			if over.begins_with("work:"):
				_focus = over.substr(5)
			_dirty()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var act := _act_at(_design_of(event.position))
		if act != "":
			_act(act)
			accept_event()


func _act(act: String) -> void:
	if act.begins_with("pos:"):
		pick_position(act.substr(4))
	elif act.begins_with("work:"):
		press_work(act.substr(5))
	elif act == "ready":
		press_ready()


func _design_of(p: Vector2) -> Vector2:
	var area := UiScale.area()
	return (p - UiScale.frame_offset_for(area)) / UiScale.frame_scale_for(area)


func _act_at(p: Vector2) -> String:
	_build()
	for h: Dictionary in _hits:
		if (h.rect as Rect2).has_point(p):
			return String(h.act)
	return ""


func _dirty() -> void:
	queue_redraw()


## The design-frame rects of the two docks and the clear middle, and the hit rects (a test reads them).
func rects() -> Dictionary:
	_build()
	return {"left": _left_rect, "right": _right_rect, "hits": _hits.duplicate()}


## Every string the panel shows now (the verbs lint reads them).
func texts() -> PackedStringArray:
	_build()
	return _texts


var _left_rect := Rect2()
var _right_rect := Rect2()
var _over := PackedStringArray()


func _text(x: float, top: float, s: String, col := UiTheme.COL_TEXT, edge := INF) -> void:
	_items.append({"t": "text", "p": Vector2(x, top + ASCENT), "s": s, "c": col, "room": edge - x})
	_texts.append(s)
	if edge != INF and x + UiTheme.width_in(s, UiTheme.SIZE_SMALL, edge - x) > edge + 0.5:
		_over.append(s)


func _text_right(right: float, top: float, s: String, col := UiTheme.COL_TEXT) -> void:
	_text(right - UiTheme.width(s, UiTheme.SIZE_SMALL), top, s, col)


## The lines that would run past their dock's inner edge (a test reads them: every line is meant to be one).
func overflow() -> PackedStringArray:
	_build()
	return _over


func _box(r: Rect2, col: Color, filled := true) -> void:
	_items.append({"t": "rect", "r": r, "c": col, "fill": filled})


func _build() -> void:
	_items.clear()
	_hits.clear()
	_texts = PackedStringArray()
	_over = PackedStringArray()
	_build_left()
	_build_right()


func _build_left() -> void:
	var x0 := EDGE
	var x := x0 + PAD
	var w := LEFT_W - 2.0 * PAD
	var right := x + w
	var y := EDGE + PAD
	var first := _items.size()
	_text(x, y, "DEPLOY", UiTheme.COL_GOLD)
	_text_right(right, y, UiTheme.clock(_left), UiTheme.COL_BAD_TEXT if _left <= 5.0 else UiTheme.COL_TEXT)
	y += ROW
	for i in WarDeploy.AT.size():
		var id: String = WarDeploy.AT[i]
		var words: Dictionary = SHORT[id]
		var row := Rect2(x - 3.0, y - 1.0, w + 6.0, ROW - 1.0)
		if id == _at:
			_box(row, ROW_ON)
			_box(row, UiTheme.COL_GOLD_MID, false)
		elif _hover == "pos:" + id:
			_box(row, ROW_HOVER)
		_hits.append({"rect": row, "act": "pos:" + id})
		_text(x, y, "%d  %s" % [i + 1, words.name], UiTheme.COL_GOLD if id == _at else UiTheme.COL_TEXT, right)
		y += ROW
		if id == _at:
			_text(x + 2.0, y, "+ " + String(words.gives), UiTheme.COL_TEXT, right)
			y += LINE
			_text(x + 2.0, y, "- " + String(words.costs), UiTheme.COL_BAD_TEXT, right)
			if words.has("warns"):  # (CW3 fix wave: off the gate the archers still shoot from the wall walk, far from the line)
				y += LINE
				_text(x + 2.0, y, "! " + String(words.warns), UiTheme.COL_DIM, right)
			y += LINE + 2.0
	y += 2.0
	_text(x, y, "WORKS", UiTheme.COL_DIM)
	_text_right(right, y, "Faith: free" if faith() < 0 else "Faith %d" % faith(), UiTheme.COL_GOLD)
	y += LINE + 1.0
	for work: String in ["stakes", "oil", "barricade"]:
		var ww := WarDeploy.work_words(work)
		var ok := affordable(work)
		var n := int(_works[work])
		var row := Rect2(x - 3.0, y - 1.0, w + 6.0, ROW - 1.0)
		if n > 0:
			_box(row, ROW_ON)
			_box(row, UiTheme.COL_GOLD_MID, false)
		elif _hover == "work:" + work:
			_box(row, ROW_HOVER)
		_hits.append({"rect": row, "act": "work:" + work})
		var col := UiTheme.COL_GOLD if n > 0 else (UiTheme.COL_TEXT if ok else UiTheme.COL_DIM)
		_text(x, y, "%s  %s" % [WORK_KEYS[work], ww.name], col)
		var most := int(WarDeploy.WORKS[work].most)
		var cost := int(WarDeploy.WORKS[work].faith)
		var pips := float(most) * 9.0
		_text_right(right - pips - 2.0, y, "%d" % cost, UiTheme.COL_TEXT if ok else UiTheme.COL_BAD_TEXT)
		for k in most:
			var pip := Rect2(right - pips + float(k) * 9.0, y + 2.0, 7.0, 7.0)
			_box(pip, UiTheme.COL_GOLD if k < n else Color(0.0, 0.0, 0.0, 0.5))
			_box(pip, UiTheme.COL_GOLD_MID if ok or k < n else UiTheme.COL_DIM, false)
		y += ROW
	_text(x + 2.0, y, String(WORK_SHORT.get(_focus, "")), UiTheme.COL_DIM, right)  # the work under the cursor, or the last one pressed
	y += LINE + 2.0
	var spent := price()
	_text(x, y, "Works cost nothing." if faith() < 0 else "Works %d  left %d" % [spent, faith() - spent], UiTheme.COL_TEXT, right)
	y += LINE + 3.0
	var button := Rect2(x, y, w, 19.0)
	_box(button, Color(0.52, 0.4, 0.1, 0.95) if _hover == "ready" else Color(0.36, 0.28, 0.07, 0.95))
	_box(button, UiTheme.COL_GOLD, false)
	_hits.append({"rect": button, "act": "ready"})
	var label := "READY  (Enter)"
	_text(x + (w - UiTheme.width(label, UiTheme.SIZE_SMALL)) * 0.5, y + 3.0, label, UiTheme.COL_TEXT)
	y += 19.0 + 3.0
	_text(x, y, KEYS_LINE, UiTheme.COL_DIM, right)
	y += LINE + PAD
	_left_rect = Rect2(x0, EDGE, LEFT_W, y - EDGE)
	_items.insert(first, {"t": "rect", "r": _left_rect, "c": NEUTRAL, "fill": true})
	_items.insert(first + 1, {"t": "rect", "r": _left_rect, "c": UiTheme.COL_GOLD_DARK, "fill": false})


func _build_right() -> void:
	var x0 := VIEW.x - EDGE - RIGHT_W
	var x := x0 + PAD
	var w := RIGHT_W - 2.0 * PAD
	var right := x + w
	var y := EDGE + PAD
	var first := _items.size()
	# Crusade War 3 (spec 8.5): who leads Halcyon and what he does, before what he brings.
	_text(x, y, "HALCYON'S COMMANDER", UiTheme.COL_GOLD, right)
	y += LINE
	var lead_id := String(options.get("commander", WarCommander.MARSHAL))
	var lead_name := String(options.get("commander_name", ""))
	var lead_title := String(options.get("commander_title", WarCommander.words(lead_id).title))
	var shown := lead_title.substr(0, 1).to_upper() + lead_title.substr(1)
	if lead_name != "":  # the name on one line, the temperament under it (a dock is 130 wide: both together run past its edge)
		_text(x, y, lead_name, UiTheme.COL_TEXT, right)
		y += LINE
	_text(x, y, shown, UiTheme.COL_BAD_TEXT if lead_id != WarCommander.MARSHAL else UiTheme.COL_TEXT, right)
	y += LINE
	for line in UiTheme.wrap(String(options.get("commander_tell", WarCommander.words(lead_id).tell)), w, UiTheme.SIZE_SMALL):
		_text(x + 2.0, y, line, UiTheme.COL_DIM, right)
		y += LINE
	y += 4.0
	_text(x, y, "HALCYON BRINGS", UiTheme.COL_GOLD, right)
	y += LINE
	var town := String(options.get("town_name", ""))
	_text(x, y, "Crusade %d at %s" % [int(options.get("level", 1)), town], UiTheme.COL_DIM, right)
	y += ROW
	var tools: Array = options.get("tools", [])
	if tools.is_empty():
		_text(x, y, NOTHING_NEW, UiTheme.COL_TEXT, right)
		y += LINE
	for t: Dictionary in tools:
		_text(x, y, String(t.brings), UiTheme.COL_BAD_TEXT, right)
		y += LINE
		_text(x + 3.0, y, String(t.get("short", t.answer)), UiTheme.COL_TEXT, right)
		y += LINE + 2.0
	y += 4.0
	_text(x, y, "YOUR HOST", UiTheme.COL_GOLD)
	y += ROW
	_text(x, y, "Host %d, veterans %d/%d" % [int(options.get("host", 0)), int(options.get("veterans", 0)), int(options.get("vet_cap", 0))], UiTheme.COL_TEXT, right)
	y += LINE + 1.0
	var named: Array = options.get("named", [])
	if not named.is_empty():  # Crusade War 3 (spec 7.4): pips then name, then kills and battles under it; a dock that would run off the screen with them (the highest levels) gives one line each
		var tall := float(named.size()) * (2.0 * LINE - 1.0) + LINE + 1.0
		var roomy := y + tall + (LINE + 1.0) * 2.0 + PAD <= VIEW.y - EDGE
		for v: Dictionary in named:
			for i in int(v.rank):
				_box(Rect2(x + float(i) * 4.0, y + 3.0, 3.0, 3.0), UiTheme.COL_GOLD)
			_text(x + 12.0, y, String(v.name), UiTheme.COL_TEXT, right)
			y += LINE - 1.0
			if roomy:
				_text(x + 12.0, y, "%s, %s" % [HubStatus.counted(int(v.kills), "kill"), HubStatus.counted(int(v.battles), "battle")], UiTheme.COL_DIM, right)  # (the pips are the rank: the title and the counts do not fit one line of a dock)
				y += LINE
		if roomy:
			_text(x, y, "They hold the centre.", UiTheme.COL_DIM, right)
			y += LINE + 1.0
		else:
			y += 2.0
	var cost := int(options.get("fallen_cost", 1))
	var line := "Fall: -%d believer%s" % [cost, "" if cost == 1 else "s"]
	var believers := int(options.get("believers", -1))
	if believers >= 0:
		line += " (%d%%)" % Conquest.percent(believers, Conquest.population(String(options.get("town", ""))))
	_text(x, y, line, UiTheme.COL_BAD_TEXT, right)
	y += LINE + 1.0
	_text(x, y, "Banners on walls: %d" % int(options.get("trophies", 0)), UiTheme.COL_TEXT, right)
	y += LINE + PAD
	_right_rect = Rect2(x0, EDGE, RIGHT_W, y - EDGE)
	_items.insert(first, {"t": "rect", "r": _right_rect, "c": NEUTRAL, "fill": true})
	_items.insert(first + 1, {"t": "rect", "r": _right_rect, "c": UiTheme.COL_GOLD_DARK, "fill": false})


func _draw() -> void:
	_build()
	var area := UiScale.area()
	_origin = UiScale.frame_offset_for(area)
	_scale = UiScale.frame_scale_for(area)
	draw_set_transform(_origin, 0.0, Vector2(_scale, _scale))
	for it: Dictionary in _items:
		if it.t == "rect":
			if it.fill:
				draw_rect(it.r, it.c)
			else:
				draw_rect(it.r, it.c, false, 1.0)
		else:
			UiTheme.text_in(self, it.p, it.s, it.room, UiTheme.SIZE_SMALL, it.c)


## The ghosts on the field (a node of the ground plane, drawn in ground units: the plane's basis turns them into the iso view). `items` is a director's
## deploy_ghosts(); `col` the god's colour. Each row is one faint filled band with a thin outline; the works are small icons; the foe's approach one
## dashed arrow.
class Ghosts extends Node2D:
	const GOLD := Color("d8b23a")
	const FOE := Color("e8d9a0")
	const WIDTH := 0.07
	const BAND := 0.22
	const POT_R := 0.27
	var items: Array = []
	var col := Color("8fb8ff")

	func show_items(list: Array) -> void:
		items = list
		queue_redraw()

	func _band(a: Vector2, b: Vector2, r: float) -> PackedVector2Array:
		var dir := (b - a).normalized() if a != b else Vector2.RIGHT
		var base := dir.angle()
		var pts := PackedVector2Array()
		for i in 9:
			pts.append(b + Vector2.from_angle(base - PI * 0.5 + PI * float(i) / 8.0) * r)
		for i in 9:
			pts.append(a + Vector2.from_angle(base + PI * 0.5 + PI * float(i) / 8.0) * r)
		return pts

	func _draw() -> void:
		for g: Dictionary in items:
			match String(g.get("kind", "")):
				"row":
					var pts := _band(g.a, g.b, BAND)
					draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.14))
					var closed := pts.duplicate()
					closed.append(pts[0])
					draw_polyline(closed, Color(col.r, col.g, col.b, 0.85), WIDTH)
				"arrow":
					var dir: Vector2 = ((g.b as Vector2) - (g.a as Vector2)).normalized()
					var across := Vector2(-dir.y, dir.x)
					var tip: Vector2 = g.b
					draw_dashed_line(g.a, tip - dir * 0.6, FOE, 0.12, 0.7)
					draw_colored_polygon(PackedVector2Array([tip, tip - dir * 0.9 + across * 0.45, tip - dir * 0.9 - across * 0.45]), FOE)
				"stakes":
					var run: Vector2 = (g.b as Vector2) - (g.a as Vector2)
					var n := maxi(int(run.length() / 0.8), 1)
					var up := Vector2(-run.y, run.x).normalized() * 0.9
					for i in n + 1:
						var base_p: Vector2 = (g.a as Vector2) + run * (float(i) / float(n))
						draw_line(base_p - up * 0.3, base_p + up, GOLD, 0.16)
				"barricade":
					draw_line(g.a, g.b, GOLD, 0.55)
					var cross: Vector2 = ((g.b as Vector2) - (g.a as Vector2)).normalized() * 0.5
					for t in [0.25, 0.5, 0.75]:
						var mid: Vector2 = (g.a as Vector2).lerp(g.b, t)
						draw_line(mid - cross, mid + cross, Color(0.0, 0.0, 0.0, 0.7), 0.16)
				"pot":
					# a small translucent jar with a thin outline and a tiny flame inside: about one band wide
					var at: Vector2 = g.at
					draw_circle(at, POT_R, Color(GOLD.r, GOLD.g, GOLD.b, 0.5))
					draw_arc(at, POT_R, 0.0, TAU, 16, GOLD, WIDTH)
					draw_colored_polygon(PackedVector2Array([at + Vector2(0.0, -0.3), at + Vector2(0.1, 0.0), at + Vector2(-0.1, 0.0)]), Color(1.0, 0.6, 0.19, 0.8))
