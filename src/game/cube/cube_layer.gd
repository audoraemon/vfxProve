class_name CubeLayer
extends Node2D
## The Cube's floor markings and its Plan input (Cube Awaken §5.1, §7.1): the two entrances' routes drawn on the floor with marching dots (the
## next party's brighter), the gate slots numbered while the player plans, and the keys and clicks of Plan -- 1..slots raise or lower a gate,
## Enter or Space (or the Begin button) begins the Fight; G (or a click on the closed Believer Gate) opens the other Believer Gate, in Plan and in the
## Fight (where it costs Might: the director's rule; with a power focused or the mouse over the HUD the click is not the layer's). A child of the Cube's art, in ground units, flat (z -7: over the floor and the flat
## parts, under every person). It never names Mission (which reaches it through MissionBook): the Mission above it is found by duck typing.

const Z := -7
const ROUTE_NEXT := Color(1.0, 0.55, 0.3, 0.95)
const ROUTE_LATER := Color(0.55, 0.78, 1.0, 0.7)
const DOT_GAP := 1.1
const DOT_SPEED := 1.2
const SLOT_PICK := 0.8
const GATE_PICK := 1.8
## The key that opens the other Believer Gate (R5; B stays Mission's believer view).
const GATE_KEY := KEY_G
## The keys of gate slots 1..9 (a chamber takes as many as it has slots).
const SLOT_KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9]

var director: CubeDirector
## func() -> Vector2: the ground point under the mouse (Battlefield.mouse_ground); unset in tests.
var mouse_ground := Callable()
## func() -> bool: true while something the layer cannot see holds the keys (tests; a host's own modal).
var blocked := Callable()
## func() -> bool: true while the mouse is over a HUD control (tests); unset: the viewport is asked.
var over_hud := Callable()

## func() -> bool: true while a power is focused (tests); unset: the Mission is asked.
var focused := Callable()

var _button: BeginButton
var _time := 0.0
var _mission_cache: Node
var _plate_on := false


func _init() -> void:
	name = "CubeLayer"
	z_index = Z
	transform = Iso.BASIS


## The Begin button on `ui` (the HUD's side of the screen, never the world viewport).
func attach_button(ui: Node) -> void:
	if ui == null or _button != null:
		return
	_button = BeginButton.new()
	_button.director = director
	_button.layer_ref = self
	_button.pressed.connect(func() -> void: _begin_pressed())
	ui.add_child(_button)
	sync()


func _exit_tree() -> void:
	release()


## Lets go of the Begin button (a layer freed outside the tree never gets _exit_tree).
func release() -> void:
	if is_instance_valid(_button):
		if _button.is_inside_tree() or (_button.get_parent() != null and _button.get_parent().is_inside_tree()):
			_button.queue_free()  # a parent mid-removal (the tree being torn down) cannot lose a child now
		else:
			_button.free()
	_button = null


## Redraw after the plan or the phase changed.
func sync() -> void:
	queue_redraw()
	_plate_on = accepts_input()
	if is_instance_valid(_button):
		_button.sync()


func _process(delta: float) -> void:
	_time += delta
	if director != null and director.phase == CubeDirector.Phase.PLAN:
		queue_redraw()  # the dots march
	if is_instance_valid(_button) and accepts_input() != _plate_on:
		sync()  # the intro ended, the Info panel opened: the plate comes or goes


## Whether a press is the layer's: the Plan is on, nothing covers the keys. False in the intro, while paused (a frozen mission gets no
## input at all), with the Info panel or the legend open, with the interface hidden, and in the Fight.
func accepts_input() -> bool:
	return director != null and director.phase == CubeDirector.Phase.PLAN and _uncovered()


## Whether the Believer Gate's key and click are the layer's: as accepts_input(), in the Fight too (the gate moves there at a Might cost).
func accepts_gate_input() -> bool:
	return director != null and (director.phase == CubeDirector.Phase.PLAN or director.phase == CubeDirector.Phase.FIGHT) and _uncovered()


## Nothing covers the keys: no host modal, not paused, no intro, no Info panel or legend, the interface shown.
func _uncovered() -> bool:
	if blocked.is_valid() and bool(blocked.call()):
		return false
	if is_inside_tree() and not can_process():
		return false
	var m := _mission()
	if m != null:
		if not bool(m.call(&"started")) or bool(m.call(&"in_intro")) or bool(m.call(&"info_open")) or bool(m.call(&"legend_open")) or bool(m.get(&"ui_hidden")):
			return false
	return true


## Whether the Info panel or the legend stands over the night.
func panel_open() -> bool:
	var m := _mission()
	return m != null and (bool(m.call(&"info_open")) or bool(m.call(&"legend_open")))


func _input(event: InputEvent) -> void:
	if handle(event) and is_inside_tree():
		get_viewport().set_input_as_handled()


## Plan's keys and clicks. True when the press was the layer's (it is then marked handled, so Mission's slot pick and the intro skip never
## see it too).
func handle(event: InputEvent) -> bool:
	var plan := accepts_input()
	var gates := accepts_gate_input()
	if not gates:
		return false
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == GATE_KEY:
			_open_gate((director.believers.open_gate + 1) % director.maze.believer_gates().size())
			return true
		var i := SLOT_KEYS.find(key)
		if plan and i >= 0 and i < director.maze.slots().size():
			_toggle(i)
			return true
		if plan and key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			_begin_pressed()
			return true
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and mouse_ground.is_valid():
		if _over_hud() or _hud_owns(event.position):
			return false  # the click is the HUD's (the Begin plate, a panel, a drawn slot or bar), not the world's
		var at: Vector2 = mouse_ground.call()
		var slots := director.maze.slots()
		if plan:
			for i in slots.size():
				if (slots[i].rect as Rect2).grow(SLOT_PICK).has_point(at):
					_toggle(i)
					return true
		if _aim_focused():
			return false  # a focused power's click is its cast (a blocker stands by the gate); G switches the gate then
		var believer := director.maze.believer_gates()
		for k in believer.size():
			if Rect2(believer[k] - Vector2.ONE * GATE_PICK, Vector2.ONE * GATE_PICK * 2.0).has_point(at):
				if k == director.believers.open_gate:
					return false  # already open: nothing to switch, so the click is the world's (a cast on the blocker)
				_open_gate(k)
				return true
	return false


## Whether the mouse is over a HUD control now.
func _over_hud() -> bool:
	if over_hud.is_valid():
		return bool(over_hud.call())
	return is_inside_tree() and get_viewport().gui_get_hovered_control() != null


## Whether the Mission above has a power focused (tests: `focused`).
func _aim_focused() -> bool:
	if focused.is_valid():
		return bool(focused.call())
	var m := _mission()
	return m != null and m.has_method(&"aim_focused") and bool(m.call(&"aim_focused"))


## Whether the Mission's drawn HUD owns the screen point (the HUD is mouse-transparent, so the viewport cannot say).
func _hud_owns(p: Vector2) -> bool:
	var m := _mission()
	return m != null and m.has_method(&"hud_owns") and bool(m.call(&"hud_owns", p))


func _open_gate(k: int) -> void:
	var words := director.set_open_gate(k)
	UiSound.play(&"ui_buzz" if words != "" else &"ui_focus")


func _toggle(i: int) -> void:
	var words := director.toggle_gate(i)
	UiSound.play(&"ui_buzz" if words != "" else &"ui_focus")


func _begin_pressed() -> void:
	if accepts_input() and director.begin():
		UiSound.play(&"ui_ready")


## The node above this one that is the running Mission (it answers in_intro() and info_open()), or null (tests).
func _mission() -> Node:
	if is_instance_valid(_mission_cache):
		return _mission_cache
	var p := get_parent()
	while p != null and not (p.has_method(&"in_intro") and p.has_method(&"info_open")):
		p = p.get_parent()
	_mission_cache = p
	return p


# --- drawing -------------------------------------------------------------------------------------------------------------------

func _draw() -> void:
	if director == null or director.maze == null:
		return
	if director.phase != CubeDirector.Phase.PLAN:
		return  # in the Fight the routes are cleared: the marching party is the signal, and dots frozen on the floor would read as a fault
	var next := director.next_entrances()
	for k in director.maze.entrance_spawns().size():
		_draw_route(director.route(k), ROUTE_NEXT if next.has(k) else ROUTE_LATER)
	var slots := director.maze.slots()
	for i in slots.size():
		var rect: Rect2 = slots[i].rect
		var col := Color(0.55, 0.9, 1.0, 0.9) if director.raised[i] else Color(1.0, 0.85, 0.4, 0.55)
		var ring := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position])
		draw_polyline(ring, col, 0.08)


## Marching dots along `path`: one every DOT_GAP, sliding on with time, and a thin line under them.
func _draw_route(path: PackedVector2Array, col: Color) -> void:
	if path.size() < 2:
		return
	draw_polyline(path, Color(col, col.a * 0.35), 0.12)
	var shift := fposmod(_time * DOT_SPEED, DOT_GAP)
	var walked := 0.0
	var next_dot := shift
	for s in path.size() - 1:
		var a := path[s]
		var b := path[s + 1]
		var seg := a.distance_to(b)
		while next_dot <= walked + seg:
			var at := a.lerp(b, (next_dot - walked) / maxf(seg, 0.0001))
			draw_circle(at, 0.13, col)
			next_dot += DOT_GAP
		walked += seg


## The Begin button: a plate above the slot row, shown in Plan only, drawn in UI units on a layer of its own. Only the plate takes the mouse
## (a Control the size of the plate), so a click anywhere else still reaches the world.
class BeginButton extends CanvasLayer:
	signal pressed

	const TEXT := "BEGIN - ENTER"
	const H := 20.0
	const GAP := 8.0

	var director: CubeDirector
	## The layer that decides when the plate is live (the intro, a covering panel and the Fight hide it).
	var layer_ref: CubeLayer
	var _hit: Control
	var _hover := false
	var _covered := false

	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS  # a panel freezes the mission as it opens, and the layer with it: the plate must still see it
		layer = 6
		name = "CubeBegin"
		_hit = Control.new()
		_hit.name = "Plate"
		_hit.mouse_filter = Control.MOUSE_FILTER_STOP
		_hit.draw.connect(_draw_plate)
		_hit.gui_input.connect(_on_input)
		_hit.mouse_exited.connect(func() -> void:
			_hover = false
			_hit.queue_redraw())
		add_child(_hit)

	## The plate in UI units for an area `view`: centred, GAP above the slot row.
	static func plate(view: Vector2) -> Rect2:
		var w := UiTheme.width(TEXT, UiTheme.TEXT_S) + 24.0
		return Rect2(roundf((view.x - w) * 0.5), Hud.slot_top_in(view) - GAP - H - 14.0, w, H)

	func _process(_delta: float) -> void:
		if layer_ref != null and layer_ref.panel_open() != _covered:
			_covered = not _covered
			layer_ref.sync()
		var r := plate(UiScale.area())
		if _hit.position != r.position or _hit.size != r.size:
			_hit.position = r.position
			_hit.size = r.size
			_hit.queue_redraw()

	func sync() -> void:
		var showing := director != null and director.phase == CubeDirector.Phase.PLAN and (layer_ref == null or layer_ref.accepts_input())
		visible = showing
		_hit.mouse_filter = Control.MOUSE_FILTER_STOP if showing else Control.MOUSE_FILTER_IGNORE
		_process(0.0)
		_hit.queue_redraw()

	func _draw_plate() -> void:
		var r := Rect2(Vector2.ZERO, _hit.size)
		_hit.draw_rect(r, Color(0.05, 0.05, 0.08, 0.86))
		UiTheme.frame(_hit, r, true)
		var w := UiTheme.width(TEXT, UiTheme.TEXT_S)
		UiTheme.text(_hit, Vector2(roundf((r.size.x - w) * 0.5), 14.0), TEXT, UiTheme.TEXT_S, UiTheme.COL_GOLD if _hover else UiTheme.COL_TEXT)

	func _on_input(event: InputEvent) -> void:
		if director == null or director.phase != CubeDirector.Phase.PLAN or (layer_ref != null and not layer_ref.accepts_input()):
			return
		if event is InputEventMouseMotion:
			if not _hover:
				_hover = true
				_hit.queue_redraw()
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			_hit.accept_event()
