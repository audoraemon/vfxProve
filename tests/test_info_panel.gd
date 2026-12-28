extends RefCounted
## The Mission Info Panel (Task 2): I opens it and the night waits, no panel in the intro or the ending, the legend and the panel never
## stand together, the pause menu's row, the picture framing (pure math), a dead person's card shows the place only, and a new mission
## shuts it. Headless: pictures are placeholders; the framing is tested as numbers.

const ClarityKit := preload("res://tests/clarity_kit.gd")


## A director whose spots are a person list a test sets, answering any key.
class SpotStub extends MissionDirector:
	var people: Array = []
	var at := Vector2(4.0, 4.0)

	func info_spot(key: String) -> Dictionary:
		if key == "folk":
			return {"people": people, "at": at, "color": Color("c8342a")}
		if key == "place":
			return {"at": at, "people": [], "color": Color("ff9a3a")}
		return super.info_spot(key)


## The pictures take the colours of the ground they show: a town's night, or a pocket's own grade (each Cube chamber has one).
static func _picture_tint(t) -> void:
	var was: StringName = City.current().id()
	City.use(&"aldermere")
	var town := InfoPanel.look_tint(Town.Look.NIGHT)
	t.check(town.b > town.r and InfoPanel.look_tint(Town.Look.DAY) == Color.WHITE, "a town's pictures are blue at night, untinted by day")
	City.use(&"cube_t4")
	var gold := InfoPanel.look_tint(Town.Look.NIGHT)
	t.check(gold.r > gold.b, "The Ancient Tree's pictures are gold, as its chamber is (%s)" % gold)
	City.use(&"cube_t2")
	var blue := InfoPanel.look_tint(Town.Look.NIGHT)
	t.check(blue.b > blue.r and blue != town, "The Young Tree's are its own blue (%s)" % blue)
	City.use(was)


static func run(t) -> void:
	MissionInfo.extra.clear()
	_opens_and_freezes(t)
	_not_in_intro_or_ending(t)
	_legend_exclusive(t)
	_pause_row(t)
	_frame_math(t)
	_dead_spot(t)
	_header_fits(t)
	_restart_closes(t)
	_pages(t)
	_picture_tint(t)
	await _frozen_clock(t)
	await _freed_after_close(t)
	_question_click_sound(t)
	await _replay_line(t)
	MissionInfo.extra.clear()
	UiScale.clear_test_area()


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


## A mission with just what the panel touches (as test_legend's): a battlefield's HUD layer, rules (with a director), aim and HUD.
static func _mission(director: MissionDirector = null) -> Mission:
	var m := Mission.new()
	m._bf = Battlefield.new()
	m._bf.hud_layer = CanvasLayer.new()
	m._rules = Rules.new()
	m._rules.director = director
	m._aim = Targeting.new()
	m._hud = Hud.new()
	return m


static func _drop(m: Mission) -> void:
	if m.legend_open():
		m._legend.close()
	if m.info_open():
		m._info.close()
	m._bf.hud_layer.free()
	m._bf.free()
	m._rules.free()
	m._aim.free()
	m._hud.free()
	m.free()


static func _person(at: Vector2, alive := true) -> Person:
	var p := Person.new()
	p.ground_pos = at
	p.state = DummyEnemy.State.WANDER if alive else DummyEnemy.State.DEAD
	return p


static func _opens_and_freezes(t) -> void:
	var m := _mission()
	t.check(Mission.toggles_info(_key(KEY_I)) and not Mission.toggles_info(_key(KEY_H)), "I is the panel's key, only I")
	var echo := _key(KEY_I)
	echo.echo = true
	t.check(not Mission.toggles_info(echo), "a held I does not toggle")
	t.check(not m.info_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "closed: the night runs")
	m._unhandled_input(_key(KEY_I))
	t.check(m.info_open() and m.process_mode == Node.PROCESS_MODE_DISABLED, "I opens it and the night waits")
	var clock := m._rules.time_left
	var rules := m.rules()
	m._unhandled_input(_key(KEY_R))
	t.check(m.rules() == rules and m.rules().time_left == clock and m.info_open(), "R fed to the mission does nothing under it")
	m._unhandled_input(_key(KEY_I))
	t.check(not m.info_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "I again closes it and lets the night go")
	m._unhandled_input(_key(KEY_I))
	m._info._unhandled_input(_key(KEY_I))
	t.check(not m.info_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "I to the panel closes it")
	m._unhandled_input(_key(KEY_I))
	m._info._unhandled_input(_key(KEY_ESCAPE))
	t.check(not m.info_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "Esc to the panel closes it and the night goes on")
	# F1 hid the interface: I brings it back, so the panel is seen (final review I2).
	m.set_ui_hidden(true)
	m._unhandled_input(_key(KEY_I))
	t.check(m.info_open() and not m.ui_hidden and m._bf.hud_layer.visible, "I with the interface hidden brings it back and shows the panel")
	m._info._unhandled_input(_key(KEY_I))
	_drop(m)


static func _not_in_intro_or_ending(t) -> void:
	var m := _mission()
	m._intro_left = 2.0
	m._unhandled_input(_key(KEY_I))
	t.check(not m.info_open() and m.open_info() == null and m.process_mode == Node.PROCESS_MODE_INHERIT, "not during the intro tour")
	m._intro_left = 0.0
	m._ending = true
	m._unhandled_input(_key(KEY_I))
	t.check(not m.info_open() and m.open_info() == null, "not in the ending")
	m._ending = false
	var bare := Mission.new()
	t.check(bare.open_info() == null and not bare.info_open(), "not before the mission has started")
	bare.free()
	_drop(m)


static func _legend_exclusive(t) -> void:
	var m := _mission()
	m.open_info()
	m._unhandled_input(_key(KEY_H))
	t.check(m.legend_open() and not m.info_open() and m.process_mode == Node.PROCESS_MODE_DISABLED, "H while the panel is open closes it and opens the legend")
	m._unhandled_input(_key(KEY_I))
	t.check(m.info_open() and not m.legend_open() and m.process_mode == Node.PROCESS_MODE_DISABLED, "I while the legend is open closes it and opens the panel")
	m._info._unhandled_input(_key(KEY_H))
	t.check(m.legend_open() and not m.info_open(), "H to the panel itself does the same")
	m._legend._unhandled_input(_key(KEY_I))
	t.check(m.info_open() and not m.legend_open(), "I to the legend itself does the same")
	m._info._unhandled_input(_key(KEY_ESCAPE))
	t.check(not m.info_open() and not m.legend_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "then Esc lets the night go")
	_drop(m)


static func _pause_row(t) -> void:
	var pause := PauseMenu.new().setup(false, Settings.new(), "user://test_info_settings.cfg")
	t.check(pause.actions().has("info") and String(pause._menu.items[2].label) == "Mission info", "the pause menu has a Mission info row")
	var endless := PauseMenu.new().setup(false, Settings.new(), "user://test_info_settings.cfg", true)
	t.check(endless.actions().has("info"), "and so does Endless Night's")
	var memory := PauseMenu.new().setup(false, Settings.new(), "user://test_info_settings.cfg", false, false, true)
	t.check(not memory.actions().has("info"), "Remembrance's pause has none")
	var game := Game.new()
	var m := _mission()
	game._mission = m
	game._pause = pause
	m.set_frozen(true)  # what _open_pause does first
	game._on_pause_action("info")
	t.check(m.info_open() and m._info.from_pause and pause.process_mode == Node.PROCESS_MODE_DISABLED and m.process_mode == Node.PROCESS_MODE_DISABLED,
		"the row opens the panel and the menu steps away")
	m._info._unhandled_input(_key(KEY_ESCAPE))
	t.check(not m.info_open() and pause.process_mode == Node.PROCESS_MODE_INHERIT and m.process_mode == Node.PROCESS_MODE_DISABLED,
		"Esc returns to the pause menu with the night still frozen")
	game._on_pause_action("info")
	m._info._unhandled_input(_key(KEY_I))
	t.check(not m.info_open() and pause.process_mode == Node.PROCESS_MODE_INHERIT and m.process_mode == Node.PROCESS_MODE_DISABLED,
		"I does the same")
	m.set_frozen(false)  # Resume
	t.check(m.process_mode == Node.PROCESS_MODE_INHERIT, "Resume lets the night go")
	m._intro_left = 2.0
	game._on_pause_action("info")
	t.check(not m.info_open() and pause.process_mode == Node.PROCESS_MODE_INHERIT, "in the intro the row opens nothing")
	game._mission = null
	game._pause = null
	_drop(m)
	game.free()
	pause.free()
	endless.free()
	memory.free()


static func _frame_math(t) -> void:
	var a := _person(Vector2(0.0, 0.0))
	var b := _person(Vector2(8.0, 2.0))
	var f := InfoShot.frame_for({"people": [a, b], "at": Vector2.ZERO})
	# bounds 8 x 2, padded 2.0 each side: 12 x 6, then grown to 4:3 (the wide side rules): 12 x 9, centred on (4, 1).
	t.check(is_equal_approx(f.size.x, 12.0) and is_equal_approx(f.size.y, 9.0) and f.get_center().is_equal_approx(Vector2(4.0, 1.0)),
		"people bounds padded by 2.0 and grown to 4:3 (%s)" % [f])
	var one := InfoShot.frame_for({"people": [a], "at": Vector2.ZERO})
	t.check(is_equal_approx(one.size.x, 6.0) and is_equal_approx(one.size.y, 4.5) and one.get_center().is_equal_approx(Vector2.ZERO),
		"one person: the 6 x 4.5 least box (%s)" % [one])
	var place := InfoShot.frame_for({"at": Vector2(3.0, -2.0), "people": []})
	t.check(is_equal_approx(place.size.x, 6.0) and is_equal_approx(place.size.y, 4.5) and place.get_center().is_equal_approx(Vector2(3.0, -2.0)),
		"a ground point: 6 x 4.5 centred on it (%s)" % [place])
	t.check(not InfoShot.frame_for({}).has_area(), "an empty spot has no picture")
	var t1 := _person(Vector2(0, 0))
	var t2 := _person(Vector2(1, 9))
	var tall := InfoShot.frame_for({"people": [t1, t2]})
	t.check(is_equal_approx(tall.size.y, 13.0) and is_equal_approx(tall.size.x, 13.0 * 4.0 / 3.0), "a tall group grows the width to 4:3 (%s)" % [tall])
	var view := InfoShot.view_for(InfoShot.frame_for({"at": Vector2.ZERO}))
	t.check(is_equal_approx(view.size.x / view.size.y, 4.0 / 3.0), "the screen view is 4:3 (%s)" % [view])
	t.check(InfoShot.frame_for({"people": [_person(Vector2(5, 5), false)]}).has_area() == false, "only the dead and no point: no picture")
	for p in [a, b, t1, t2]:
		p.free()


static func _dead_spot(t) -> void:
	var living := _person(Vector2(2.0, 3.0))
	var dead := _person(Vector2(-4.0, 1.0), false)
	var stub := SpotStub.new()
	stub.people = [dead]
	var m := _mission(stub)
	MissionInfo.extra["__dead"] = {"purpose": "x", "cards": [
		{"title": "The one", "text": "He stands.", "spot": "folk"}, {"title": "The place", "text": "A door.", "spot": "place"},
		{"title": "None", "text": "Nothing.", "spot": ""}]}
	m._rules.mission = MissionDef.new()
	m._rules.mission.id = "__dead"
	m._rules.mission.name = "Dead"
	var panel := m.open_info()
	var cards: Array = panel.cards_shown()
	t.check(cards.size() == 3, "three cards (%d)" % cards.size())
	t.check(not bool(cards[0]["ring"]) and bool(cards[0]["picture"]) and (cards[0]["frame"] as Rect2).get_center().is_equal_approx(Vector2(-4.0, 1.0)),
		"a dead person's card: the place where he fell, no ring on him (%s)" % [cards[0]])
	t.check(bool(cards[1]["ring"]) and (cards[1]["ring_at"] as Vector2).is_equal_approx(Vector2(4.0, 4.0)) and cards[1]["color"] == Color("ff9a3a"),
		"a place spot rings its ground point in its colour")
	t.check(not bool(cards[2]["picture"]) and not bool(cards[2]["ring"]), "a card with no spot has no picture")
	t.check(panel.card_picture_rect(2) == Rect2() and panel.card_picture_rect(0).has_area() and panel.card_picture_rect(1).has_area(),
		"a card with no spot has no picture rect (a text card); one with a spot has")
	m._info.close()
	stub.people = [living, dead]
	panel = m.open_info()
	cards = panel.cards_shown()
	t.check(bool(cards[0]["ring"]) and (cards[0]["ring_at"] as Vector2).is_equal_approx(Vector2(2.0, 3.0)) and cards[0]["color"] == Color("c8342a"),
		"with a living one the ring is on him alone, in the spot's colour (%s)" % [cards[0]])
	m._info.close()
	MissionInfo.extra.clear()
	_drop(m)
	living.free()
	dead.free()


## A long header (a 3-line purpose, 2-line Goal and Lose) never overlaps the card row: the row moves down and the pictures shrink (P11).
static func _header_fits(t) -> void:
	var m := _mission(SpotStub.new())
	MissionInfo.extra["__long"] = {"purpose": "A long purpose that runs over three lines of the header because it keeps on going with word after word after word, "
		+ "until the third line is full and there is still a little more to say here.", "cards": [
		{"title": "A", "text": "x", "spot": "place"}, {"title": "B", "text": "y", "spot": ""}]}
	m._rules.mission = MissionDef.new()
	m._rules.mission.id = "__long"
	m._rules.mission.name = "Long"
	m._rules.mission.goal = "Show three crowds three different signs, before the priests' sermon ends and the whole town goes home again"
	m._rules.mission.lose = "The sermon ends with a crowd unconvinced, or dawn comes, or the priests explain every single sign away"
	var panel := m.open_info()
	var top := panel.card_picture_rect(0)
	t.check(top.has_area() and panel.header_bottom() + InfoPanel.HEAD_GAP <= top.position.y + 0.01,
		"a tall header ends (%.1f) above the card row (%.1f)" % [panel.header_bottom(), top.position.y])
	t.check(top.size.y < InfoPanel.PIC_H and top.size.y >= InfoPanel.MIN_PIC_H and is_equal_approx(top.end.y, InfoPanel.CARDS_TOP + InfoPanel.PIC_H),
		"the picture shrank to fit and kept its bottom (%s)" % [top])
	m._info.close()
	m._rules.mission.goal = "Short"
	m._rules.mission.lose = "Short"
	MissionInfo.extra["__long"]["purpose"] = "Short."
	panel = m.open_info()
	t.check(panel.card_picture_rect(0) == InfoPanel.picture_rect(0), "a short header leaves the row where it was")
	m._info.close()
	MissionInfo.extra.clear()
	_drop(m)


static func _restart_closes(t) -> void:
	var m := _mission()
	m.open_info()
	t.check(m.info_open() and m.process_mode == Node.PROCESS_MODE_DISABLED, "open")
	m._close_info()  # what start() and next_act() do first
	t.check(not m.info_open() and m.process_mode == Node.PROCESS_MODE_INHERIT, "a new mission or act shuts it and lets the night go")
	_drop(m)


static func _pages(t) -> void:
	var m := _mission()
	MissionInfo.extra["__six"] = {"purpose": "x", "cards": []}
	var cards: Array = []
	for i in 6:
		cards.append({"title": "Card %d" % i, "text": "Text.", "spot": "@%d,0" % i})
	MissionInfo.extra["__six"]["cards"] = cards
	m._rules.mission = MissionDef.new()
	m._rules.mission.id = "__six"
	m._rules.director = MissionDirector.new()
	var panel := m.open_info()
	t.check(panel.page == 0 and panel.cards_shown().size() == 4, "four cards to a page")
	panel._unhandled_input(_key(KEY_RIGHT))
	t.check(panel.page == 4 and panel.cards_shown().size() == 2, "Right: the next four")
	panel._unhandled_input(_key(KEY_RIGHT))
	t.check(panel.page == 4, "no page past the last")
	panel._unhandled_input(_key(KEY_LEFT))
	t.check(panel.page == 0, "Left: back")
	panel._unhandled_input(_key(KEY_LEFT))
	t.check(panel.page == 0, "no page before the first")
	m._info.close()
	MissionInfo.extra.clear()
	m._rules.director = null
	_drop(m)


## A director that counts the frames it is stepped (the night's own clock, beside Rules.time_left).
class StepStub extends MissionDirector:
	var steps := 0

	func step(delta: float) -> void:
		steps += 1
		super(delta)


## The night waits while the panel is open (ruling P7-1): a real Rules and director in the tree under a holder node that takes the process mode the
## mission's own freeze sets (the Mission itself builds a whole battlefield in _ready, so it stays out of the tree). Frames pass with that mode
## disabled and neither the rules' clock nor the director's step count moves. Nothing here writes time_left.
static func _frozen_clock(t) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var stub := StepStub.new()
	var s := ClarityKit.world(MissionBook.get_mission("lost_lamb"), stub)
	var m := _mission()
	m._rules.free()
	m._rules = s.rules
	var holder := Node.new()
	holder.add_child(s.rules)
	tree.root.add_child(holder)
	await t.process_frame
	await t.process_frame
	var running_clock: float = s.rules.time_left
	var running_steps := stub.steps
	await t.process_frame
	await t.process_frame
	t.check(s.rules.time_left != running_clock and stub.steps > running_steps, "control: with the night running, frames move its clock and its director (%d -> %d steps)" % [running_steps, stub.steps])
	m.open_info()
	holder.process_mode = m.process_mode  # what the freeze set on the mission, which its children inherit
	t.check(m.process_mode == Node.PROCESS_MODE_DISABLED and not s.rules.can_process(), "open: the mission is disabled and so its rules are not processed")
	var clock: float = s.rules.time_left
	var steps := stub.steps
	for i in 5:
		await t.process_frame
	t.check(s.rules.time_left == clock and stub.steps == steps, "five frames pass and the night's clock and its director stand (%s, %d steps)" % [s.rules.time_left, stub.steps - steps])
	m._info.close()
	holder.process_mode = m.process_mode
	for i in 3:
		await t.process_frame
	t.check(s.rules.time_left != clock and stub.steps > steps, "closed: the night goes on")
	tree.root.remove_child(holder)
	holder.remove_child(s.rules)
	holder.free()
	m._rules = Rules.new()  # (_drop frees the mission's own)
	_drop(m)
	ClarityKit.done(s)


## The panel and its pictures are freed once it closes (ruling P7-2).
static func _freed_after_close(t) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var m := _mission(MissionDirector.new())
	MissionInfo.extra["__free"] = {"purpose": "x", "cards": [
		{"title": "A", "text": "One.", "spot": "@1,1"}, {"title": "B", "text": "Two.", "spot": "@5,2"}, {"title": "C", "text": "Three.", "spot": "@-3,4"}]}
	m._rules.mission = MissionDef.new()
	m._rules.mission.id = "__free"
	tree.root.add_child(m._bf.hud_layer)
	var panel := m.open_info()
	await t.process_frame
	var shots: Array = []
	for c in panel.get_children():
		if c is InfoShot:
			shots.append(c)
	t.check(shots.size() == 3, "open: one picture node per shown card (%d)" % shots.size())
	var panel_id := panel.get_instance_id()
	panel.close()
	await t.process_frame
	await t.process_frame
	t.check(not is_instance_id_valid(panel_id) and m._info == null, "closed: the panel is freed")
	var gone := true
	for sh in shots:
		gone = gone and not is_instance_valid(sh)
	t.check(gone, "and so are its picture nodes")
	MissionInfo.extra.clear()
	tree.root.remove_child(m._bf.hud_layer)
	_drop(m)


## A Hud whose "?" sits where the test clicks.
class QuestionHud extends Hud:
	func info_button_rect() -> Rect2:
		return Rect2(10.0, 10.0, 20.0, 12.0)


static func _click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	return e


## The "?" click plays ui_click once, and not at all when the panel does not open (ruling P7-4).
static func _question_click_sound(t) -> void:
	var m := _mission()
	m._hud.free()
	m._hud = QuestionHud.new()
	UiSound.asked.clear()
	m._unhandled_input(_click(Vector2(15.0, 15.0)))
	t.check(m.info_open() and Array(UiSound.asked) == [&"ui_click"], "the ? click opens the panel with one click sound (%s)" % [UiSound.asked])
	m._info.close()
	m._ending = true
	UiSound.asked.clear()
	m._unhandled_input(_click(Vector2(15.0, 15.0)))
	t.check(not m.info_open() and UiSound.asked.is_empty(), "where the panel will not open the ? click is silent (%s)" % [UiSound.asked])
	m._ending = false
	_drop(m)


## Mission Info's "Replay tips" line (Task 10): none without a Tips node (or with tips off), a click on it asks once, inside the panel at every size.
static func _replay_line(t) -> void:
	Tips.reset()
	var m := _mission()
	m._unhandled_input(_key(KEY_I))
	var panel := m._info
	var none: bool = not Tips.on() and panel.replay_rect() == Rect2()
	var asked := [0]
	panel.replay_asked.connect(func() -> void: asked[0] += 1)
	panel._gui_input(_click(Vector2(500.0, 340.0)))
	t.check(none and asked[0] == 0, "no Tips node: no replay line, and no click asks")
	m._info.close()
	_drop(m)
	var settings_path := "user://test_info_tips.cfg"
	var tips := Tips.new().setup(Settings.new(), settings_path)
	t.root.add_child(tips)
	await t.process_frame
	m = _mission()
	m._unhandled_input(_key(KEY_I))
	panel = m._info
	asked[0] = 0
	panel.replay_asked.connect(func() -> void: asked[0] += 1)
	t.check(Tips.on() and panel.replay_rect().has_area(), "with Tips on the line has a rectangle")
	for area in [Vector2i(640, 360), Vector2i(960, 540), Vector2i(1920, 1080)]:
		UiScale.set_test_area(area)
		panel.size = Vector2(area)
		var r := panel.replay_rect()
		t.check(Rect2(Vector2.ZERO, Vector2(area)).encloses(r) and r.has_area(), "%s: the line is inside the area" % [area])
		var frame_in := UiScale.frame_offset_for(Vector2(area)) + InfoPanel.PANEL.end * UiScale.frame_scale_for(Vector2(area))
		t.check(r.end.x <= frame_in.x + 0.01 and r.end.y <= frame_in.y + 0.01, "%s: and inside the panel" % [area])
	UiScale.set_test_area(Vector2i(640, 360))
	panel.size = Vector2(640, 360)
	panel._gui_input(_click(Vector2(5.0, 5.0)))
	t.check(asked[0] == 0 and m.info_open(), "a click elsewhere does not ask")
	panel._gui_input(_click(panel.replay_rect().get_center()))
	t.check(asked[0] == 1, "a click on the line emits replay_asked once (%d)" % asked[0])
	t.check(not m.info_open(), "and the mission closes the panel (then Tips.replay queues the night's cards)")
	_drop(m)
	tips.free()
	Tips.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(settings_path))
