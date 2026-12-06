extends RefCounted
## The Mission Info Panel (Task 2): I opens it and the night waits, no panel in the intro or the ending, the legend and the panel never
## stand together, the pause menu's row, the picture framing (pure math), a dead person's card shows the place only, and a new mission
## shuts it. Headless: pictures are placeholders; the framing is tested as numbers.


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


static func run(t) -> void:
	MissionInfo.extra.clear()
	_opens_and_freezes(t)
	_not_in_intro_or_ending(t)
	_legend_exclusive(t)
	_pause_row(t)
	_frame_math(t)
	_dead_spot(t)
	_restart_closes(t)
	_pages(t)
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
	# The clock is never touched while it is open: 60 frames of the (disabled) mission change nothing.
	m.open_info()
	var open_clock := m._rules.time_left
	for i in 60:
		m._rules.time_left = open_clock  # a disabled node is not processed; nothing here advances it
	t.check(m._rules.time_left == open_clock and m.process_mode == Node.PROCESS_MODE_DISABLED, "the clock stands while it is open")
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
