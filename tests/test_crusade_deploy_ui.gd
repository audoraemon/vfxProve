extends RefCounted
## Crusade War 2 Task 7 (spec 4.1-4.3; CW2-5, CW2-8, CW2-11): the Deploy panel (words, Faith arithmetic and greying, keys, the countdown, Ready), the
## ghosts of a choice, the Mission's deploy inside intro time (the opening's any-key skip never skips it, Esc holds the countdown, a scripted or
## slotless run has none), and Game's payment when the clock starts (once, in the one write; nothing for leaving during the deploy; no refund).

const FILE := "user://test_cw2_deploy"


static func run(t) -> void:
	await t.process_frame
	_options(t)
	_words(t)
	_layout(t)
	_faith(t)
	_keys(t)
	_clock(t)
	_default(t)
	_archer_warning(t)
	_ghosts(t)
	_settle(t)
	await _mission(t)
	_game(t)
	City.use(&"aldermere")


static func _slot(faith := 120, crusades := 2) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": 198, "capital": 385}
	s.night = 6
	s.faith = faith
	s.crusades = {"aldermere": crusades}
	s.trophies = {"aldermere": 3}
	s.veterans = {"aldermere": 6}
	s.crusade_at = {"aldermere": s.night}
	return s


static func _def(slot: GodSlot) -> MissionDef:
	return GodNight.def_for(slot, CrusadeBook.ID, "aldermere")


static func _panel(slot: GodSlot) -> CrusadeDeploy:
	return CrusadeDeploy.new().setup(CrusadeDeploy.options_for(_def(slot), Conquest.count_of(slot, "aldermere")))


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


static func _options(t) -> void:
	var s := _slot()
	var o := CrusadeDeploy.options_for(_def(s), 198)
	var m: CrusadeMuster = _def(s).muster
	t.check(o.town == "aldermere" and o.town_name == "Aldermere" and o.level == 3 and o.faith == 120 and o.trophies == 3 and o.veterans == 6,
		"options: the town, the level, the purse, the banners and the veterans (%s)" % [o.level])
	t.check(o.host == m.host and o.vet_cap == CrusadeMuster.veteran_cap("aldermere", 198) and o.fallen_cost == Conquest.FALLEN_COST, "options: the host, the cap, the cost of a fall")
	var names := []
	for tool: Dictionary in o.tools:
		names.append(tool.brings)
	var want := []
	for tool: String in m.tools:
		want.append(CrusadeBook.tool_words(tool).brings)
	t.check(names == want and not names.is_empty(), "options: the tools Halcyon brings are the muster's (%s)" % [names])
	var first := CrusadeDeploy.options_for(_def(_slot(120, 0)), 198)
	t.check(first.tools.is_empty() and first.level == 1, "level 1 brings nothing new")
	t.check(o["default"] == WarDeploy.DEFAULT, "no last deploy: gate with no works")
	s.deploy_last = {"aldermere": {"at": "hill", "works": {"stakes": 1, "oil": 2, "barricade": 0}}}
	t.check(CrusadeDeploy.options_for(_def(s), 198)["default"] == {"at": "hill", "works": {"stakes": 1, "oil": 2}}, "the last deploy is the default")
	t.check(_def(_slot(77)).works_faith == 77, "the def carries the purse")


static func _words(t) -> void:
	var states := []
	for faith in [120, -1, 3]:
		for crusades in [0, 2, 5]:
			states.append([faith, crusades])
	var bad := []
	var seen := 0
	for st: Array in states:
		var p := _panel(_slot(st[0], st[1]))
		for at: String in WarDeploy.AT:
			p.pick_position(at)
			for work: String in ["stakes", "oil", "barricade"]:
				p.press_work(work)
				for line in p.texts():
					seen += 1
					if not MissionVerbs.named_in(line).is_empty():
						bad.append(line)
		p.free()
	t.check(seen > 500 and bad.is_empty(), "the panel's words never name a power (%d lines; %s)" % [seen, bad.slice(0, 3)])
	var p := _panel(_slot())
	var all := " ".join(p.texts())
	for line in ["HALCYON BRINGS", "YOUR HOST", "Fall: -1 believer (90%)", "Banners on walls: 3", "Faith 120", "READY",
			"THE GATE", "THE FORD", "THE HILL", "STAKES", "OIL POT", "BARRICADE", "Crusade 3 at Aldermere"]:
		t.check(all.contains(line), "the panel says: %s" % line)
	for tool: String in (_def(_slot()).muster as CrusadeMuster).tools:
		var w := CrusadeBook.tool_words(tool)
		t.check(all.contains(String(w.brings)) and all.contains(String(CrusadeDeploy.TOOL_SHORT[tool])), "the tool and its answer are shown: %s" % w.brings)
	var level_one := _panel(_slot(120, 0))
	t.check(" ".join(level_one.texts()).contains(CrusadeDeploy.NOTHING_NEW), "level 1 says it brings nothing new")
	var free := _panel(_slot(-1))
	t.check("\n".join(free.texts()).contains("Works cost nothing.") and "\n".join(free.texts()).contains("Faith: free"), "a run with no slot shows its works free")
	p.free()
	level_one.free()
	free.free()


static func _layout(t) -> void:
	var p := _panel(_slot(120, 5))
	for at: String in WarDeploy.AT:
		p.pick_position(at)
		for work: String in ["stakes", "oil", "oil", "barricade"]:
			p.press_work(work)
		var r := p.rects()
		var left: Rect2 = r.left
		var right: Rect2 = r.right
		t.check(Rect2(Vector2.ZERO, CrusadeDeploy.VIEW).encloses(left) and Rect2(Vector2.ZERO, CrusadeDeploy.VIEW).encloses(right),
			"%s: both docks inside the 640 x 360 frame (%s, %s)" % [at, left, right])
		var middle := right.position.x - left.end.x
		t.check(middle >= 340.0 and left.size.x <= 640.0 * 0.22 and right.size.x <= 640.0 * 0.22,
			"%s: each dock is at most 22%% wide and the middle stays clear (%.0f of 640)" % [at, middle])
		t.check(left.size.y <= 245.0 and right.size.y <= 240.0, "%s: the docks are only as tall as they need (%.0f, %.0f)" % [at, left.size.y, right.size.y])
		t.check(p.overflow().is_empty(), "%s: every line fits its dock (%s)" % [at, p.overflow()])
		var inside := true
		for h: Dictionary in r.hits:
			inside = inside and left.encloses(h.rect)
		t.check(inside and r.hits.size() == 7, "%s: the seven click targets sit on the left dock" % at)
	p.free()


static func _faith(t) -> void:
	var p := _panel(_slot(12))
	var seen := []
	p.changed.connect(func(d: Dictionary) -> void: seen.append(d))
	p.press_work("stakes")
	t.check(p.price() == 10 and p.choice().works == {"stakes": 1}, "12 Faith buys the stakes (10)")
	t.check(not p.affordable("oil") and not p.affordable("barricade") and p.affordable("stakes"), "the oil pot and the barricade are greyed")
	var n := seen.size()
	p.press_work("oil")
	p.press_work("barricade")
	t.check(seen.size() == n and p.price() == 10, "a work the purse cannot reach is not bought and changes nothing")
	p.press_work("stakes")
	t.check(p.price() == 0 and p.affordable("oil"), "the stakes put back: the oil pot can be had again")
	p.free()
	var r := _panel(_slot(100))
	var counts := []
	for _i in 4:
		r.press_work("oil")
		counts.append(int(r.choice().works.get("oil", 0)))
	t.check(counts == [1, 2, 0, 1], "oil steps 0-1-2 and round (%s)" % [counts])
	r.press_work("oil")  # [1, 2, 0, 1] ended on 1: one more is 2
	r.press_work("stakes")
	r.press_work("barricade")
	t.check(r.price() == WarDeploy.price(r.choice()) and r.price() == 46, "every work: 10 + 16 + 20 = 46 (%d)" % r.price())
	var long := _panel(_slot(18))
	long.press_work("oil")
	long.press_work("oil")
	t.check(int(long.choice().works.get("oil", 0)) == 2, "two pots are 16 of 18")
	long.press_work("stakes")
	t.check(not long.choice().works.has("stakes"), "and the stakes (10) no longer fit")
	var free := _panel(_slot(-1))
	for w: String in ["stakes", "oil", "oil", "barricade"]:
		free.press_work(w)
	t.check(free.choice().works == {"stakes": 1, "oil": 2, "barricade": 1} and free.affordable("barricade"), "free: every work can be bought")
	r.free()
	long.free()
	free.free()


static func _keys(t) -> void:
	var p := _panel(_slot())
	var changes := []
	var ready := []
	p.changed.connect(func(d: Dictionary) -> void: changes.append(d))
	p.deployed.connect(func(d: Dictionary) -> void: ready.append(d))
	t.check(p.handle(_key(KEY_2)) and p.at() == "ford" and changes.back().at == "ford", "2 picks the ford")
	t.check(p.handle(_key(KEY_3)) and p.at() == "hill", "3 picks the hill")
	t.check(p.handle(_key(KEY_1)) and p.at() == "gate", "1 picks the gate")
	var n := changes.size()
	p.handle(_key(KEY_1))
	t.check(changes.size() == n, "the position already chosen changes nothing")
	t.check(p.handle(_key(KEY_Q)) and p.handle(_key(KEY_W)) and p.handle(_key(KEY_W)) and p.handle(_key(KEY_E)), "Q W W E are the panel's")
	t.check(p.choice() == {"at": "gate", "works": {"stakes": 1, "oil": 2, "barricade": 1}}, "stakes, two pots, barricade (%s)" % [p.choice()])
	t.check(not p.handle(_key(KEY_X)) and not p.handle(_key(KEY_4)), "other keys are not the panel's")
	var echo := _key(KEY_2)
	echo.echo = true
	t.check(not p.handle(echo) and p.at() == "gate", "a held key's echo does nothing")
	t.check(p.handle(_key(KEY_ENTER)) and ready.size() == 1 and ready[0] == p.choice(), "Enter is Ready, with the choice as it stands")
	t.check(not p.handle(_key(KEY_SPACE)) and ready.size() == 1, "once ready, a second press does nothing")
	p.free()
	var sp := _panel(_slot())
	var got := []
	sp.deployed.connect(func(d: Dictionary) -> void: got.append(d))
	sp.handle(_key(KEY_SPACE))
	t.check(got.size() == 1, "Space is Ready too")
	sp.free()
	# a click on a row and on the button
	var c := _panel(_slot())
	var hits: Array = c.rects().hits
	var ford_hit: Rect2 = hits.filter(func(h: Dictionary) -> bool: return h.act == "pos:ford")[0].rect
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = UiScale.frame_offset_for(UiScale.area()) + ford_hit.get_center() * UiScale.frame_scale_for(UiScale.area())
	t.check(c.handle(click) and c.at() == "ford", "a click on the ford row picks it")
	var off := click.duplicate() as InputEventMouseButton
	off.position = UiScale.frame_offset_for(UiScale.area()) + Vector2(320.0, 180.0) * UiScale.frame_scale_for(UiScale.area())
	t.check(not c.handle(off), "a click on the clear middle is not the panel's")
	c.free()


static func _clock(t) -> void:
	var p := _panel(_slot())
	var got := []
	p.deployed.connect(func(d: Dictionary) -> void: got.append(d))
	t.check(is_equal_approx(p.seconds_left(), CrusadeDeploy.DEPLOY_SECONDS) and CrusadeDeploy.DEPLOY_SECONDS == 20.0, "the countdown starts at 20 s")
	p.press_work("stakes")
	p.step(19.9)
	t.check(got.is_empty() and p.seconds_left() > 0.0, "19.9 s in: still choosing")
	p.hold(true)
	p.step(5.0)
	t.check(got.is_empty() and p.is_held() and p.seconds_left() > 0.0, "held (the pause menu): the countdown stops")
	p.hold(false)
	p.step(0.2)
	t.check(got.size() == 1 and got[0] == {"at": "gate", "works": {"stakes": 1}} and p.is_done() and p.seconds_left() == 0.0, "at 0 the current choice stands (ready emitted once)")
	p.step(5.0)
	t.check(got.size() == 1, "and never again")
	p.free()
	var q := _panel(_slot())
	var go := []
	q.deployed.connect(func(d: Dictionary) -> void: go.append(d))
	q.step(19.9)
	q.press_ready()
	t.check(go.size() == 1 and q.seconds_left() > 0.0 and q.seconds_left() < 0.2, "Ready at 0.1 s starts the clock at once")
	q.free()
	t.check("0:20" in _panel(_slot()).texts() and "0:05" in (func() -> PackedStringArray:
		var z := _panel(_slot())
		z.step(15.0)
		return z.texts()).call(), "the countdown is drawn as a clock")


static func _archer_warning(t) -> void:
	var s := _slot(15)
	var warn := "Archers stay on wall."
	var gate := _panel(s)
	t.check(gate.at() == "gate" and not warn in gate.texts().duplicate(), "the gate: no warning about the archers")
	gate.free()
	for at in ["hill", "ford"]:
		s.deploy_last = {"aldermere": {"at": at, "works": {}}}
		var p := _panel(s)
		var has := false
		for line in p.texts():
			has = has or String(line).contains(warn)
		t.check(p.at() == at and has, "a remembered %s: one line says the archers stay on wall" % at)
		p.free()


static func _default(t) -> void:
	var s := _slot(15)
	s.deploy_last = {"aldermere": {"at": "ford", "works": {"stakes": 1, "oil": 2, "barricade": 1}}}
	var p := _panel(s)
	t.check(p.at() == "ford" and p.choice().works == {"stakes": 1}, "last time's deploy is the default, cut to what 15 Faith buys (%s)" % [p.choice()])
	p.free()
	var rich := _slot(100)
	rich.deploy_last = {"aldermere": {"at": "hill", "works": {"stakes": 0, "oil": 1, "barricade": 1}}}
	var q := _panel(rich)
	t.check(q.at() == "hill" and q.choice().works == {"oil": 1, "barricade": 1}, "and whole when the purse holds it")
	q.free()


static func _ghosts(t) -> void:
	var field := WarField.fixed([0, 0, 0, 0, 0])
	for at: String in WarDeploy.AT:
		var plain := CrusadeDeploy.ghosts_for(field, {"at": at, "works": {}})
		var kinds := plain.map(func(g: Dictionary) -> String: return g.kind)
		t.check(kinds == ["row", "row", "row", "arrow"], "%s: three bands and one arrow, nothing else (%s)" % [at, kinds])
		var a := WarDeploy.anchors(field, at)
		var line_row: Dictionary = plain[0]
		t.check(((line_row.a as Vector2) + (line_row.b as Vector2)).distance_to((a.line as Vector2) * 2.0) < 0.001, "%s: the first band is centred on the position's line" % at)
		var arrow: Dictionary = plain[3]
		t.check((arrow.b as Vector2).distance_to(a.line) < (arrow.a as Vector2).distance_to(a.line), "%s: the arrow points at the line from the foe's side" % at)
	var full := CrusadeDeploy.ghosts_for(field, {"at": "ford", "works": {"stakes": 1, "oil": 2, "barricade": 1}})
	var spots := WarDeploy.work_spots(field, "ford")
	var labels := full.map(func(g: Dictionary) -> String: return String(g.label))
	t.check(labels.count("stakes") == 1 and labels.count("oil") == 2 and labels.count("barricade") == 1 and full.size() == 8, "every bought work has its icon (%s)" % [labels])
	var stakes: Dictionary = full.filter(func(g: Dictionary) -> bool: return g.label == "stakes")[0]
	t.check(stakes.a == (spots.stakes as PackedVector2Array)[0] and stakes.b == (spots.stakes as PackedVector2Array)[1], "the stakes' icon is WarDeploy's spot")
	var one := CrusadeDeploy.ghosts_for(field, {"at": "hill", "works": {"oil": 1}})
	t.check(one.filter(func(g: Dictionary) -> bool: return g.kind == "pot").size() == 1 and one.size() == 5, "one pot")
	var node := CrusadeDeploy.Ghosts.new()
	node.show_items(full)
	t.check(node.items.size() == full.size(), "the ghost node takes the list")
	node.free()
	# the camera's framing: the whole position fits the clear middle at the zoom the mission picks
	for at: String in WarDeploy.AT:
		var v := CrusadeDeploy.view_of(CrusadeDeploy.ghosts_for(field, {"at": at, "works": {"stakes": 1, "oil": 2, "barricade": 1}}))
		t.check(not v.is_empty() and v.size.x > 0.0 and v.size.y > 0.0, "%s: the ghosts have a size to frame (%s)" % [at, v.get("size", "")])
	t.check(CrusadeDeploy.view_of([]).is_empty(), "no ghosts, no framing")


static func _settle(t) -> void:
	var s := _slot(100)
	var chosen := {"d": {"at": "ford", "works": {"stakes": 1, "oil": 1}}, "price": 18}
	t.check(Game.settle_deploy(s, "aldermere", chosen) and s.faith == 82, "settle: the works are paid from the Faith (18 of 100)")
	t.check(s.deploy_last["aldermere"] == {"at": "ford", "works": {"stakes": 1, "oil": 1, "barricade": 0}}, "and kept as the town's last deploy (%s)" % [s.deploy_last])
	var poor := _slot(5)
	t.check(not Game.settle_deploy(poor, "aldermere", chosen) and poor.faith == 5 and poor.deploy_last.is_empty(), "a purse smaller than the price: nothing taken, nothing kept")
	t.check(s.in_night_works == 18 and poor.in_night_works == 0, "the price paid is kept with the open night; a refusal keeps none (%d, %d)" % [s.in_night_works, poor.in_night_works])
	var free := _slot(100)
	t.check(Game.settle_deploy(free, "aldermere", {"d": {"at": "hill", "works": {}}, "price": 0}) and free.faith == 100 and free.deploy_last["aldermere"].at == "hill",
		"price 0 (a run with no purse): nothing taken, the position kept")
	var other := _slot(100)
	t.check(not Game.settle_deploy(other, "aldermere", {}) and other.faith == 100 and other.deploy_last.is_empty(), "no deploy chosen (any other night): nothing")
	t.check(not Game.settle_deploy(other, "nowhere", chosen) and other.faith == 100, "an unknown town: nothing")


static func _mission(t) -> void:
	var slot := _slot()
	slot.deploy_last = {"aldermere": {"at": "ford", "works": {"stakes": 1}}}
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = CrusadeBook.ID
	m.board = true
	m.god_night = true
	m.look_override = Town.Look.NIGHT
	m.night_def = func() -> MissionDef: return GodNight.def_for(slot, CrusadeBook.ID, "aldermere")
	m.carried = Conquest.count_of(slot, "aldermere")
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	var order := []
	m.deploy_done.connect(func(d: Dictionary, price: int) -> void: order.append(["deploy_done", d, price]))
	m.clock_started.connect(func() -> void: order.append(["clock_started"]))
	m.start(PackedStringArray(["smite"]), 7)
	t.check(m.in_intro() and not m.deploy_open() and order.is_empty(), "the opening first: the tour runs, no panel yet")
	var any := _key(KEY_X)
	m._unhandled_input(any)  # the opening's any-key skip, pressed during the pan
	t.check(m.deploy_open() and m.in_intro() and order.is_empty(), "the any-key skip lands the opening and the deploy is up; the clock has not started")
	t.check(m._deploy.at() == "ford" and m._director.deploy() == {"at": "ford", "works": {"stakes": 1}}, "the panel opens on the last deploy, applied to the director")
	var ghosts: Array = m._ghosts.items
	t.check(not ghosts.is_empty() and ghosts == m._director.deploy_ghosts(), "its ghosts are on the field")
	t.check(not m._deploy_focus.is_empty() and float(m._deploy_focus.zoom) <= m._play_zoom(), "the camera frames the position whole")
	var fa := m._town.pocket_art as WarFieldArt
	t.check(fa != null and fa.plate_hidden, "the town's name plate is hidden while the deploy is up")
	m._unhandled_input(_key(KEY_X))
	m._unhandled_input(_key(KEY_Z))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(320.0, 180.0)
	m._unhandled_input(click)
	t.check(m.deploy_open() and order.is_empty(), "more keys and a click on the field do not skip it, nor start the clock")
	m.skip_intro()
	t.check(m.deploy_open() and order.is_empty(), "nor does skip_intro()")
	m._unhandled_input(_key(KEY_3))
	t.check(m._director.deploy().at == "hill", "a position picked is applied to the director at once")
	# Esc: the pause menu is Game's; the mission is frozen and the countdown holds
	var paused := []
	m.pause_pressed.connect(func() -> void: paused.append(true))
	m._unhandled_input(_key(KEY_ESCAPE))
	t.check(paused.size() == 1 and m.deploy_open(), "Esc asks for the pause menu and leaves the deploy up")
	m.set_frozen(true)
	var left := m._deploy.seconds_left()
	await t.process_frame
	await t.process_frame
	t.check(is_equal_approx(m._deploy.seconds_left(), left), "frozen (the pause menu): the countdown holds")
	m.set_frozen(false)
	await t.process_frame
	await t.process_frame
	t.check(m._deploy.seconds_left() < left, "resumed: it runs again")
	m._unhandled_input(_key(KEY_W))
	m._unhandled_input(_key(KEY_E))
	var choice: Dictionary = m._deploy.choice()
	t.check(m._director.deploy() == choice, "works bought are applied at once")
	m._deploy.step(100.0)  # the countdown reaches 0: the current choice stands
	t.check(not fa.plate_hidden, "and shown again when it ends")
	t.check(not m.deploy_open() and not m.in_intro() and order.size() == 2 and order[0][0] == "deploy_done" and order[1][0] == "clock_started",
		"the deploy ends, deploy_done then clock_started (%s)" % [order.map(func(o: Array) -> String: return o[0])])
	t.check(order[0][1] == choice and int(order[0][2]) == WarDeploy.price(choice) and m._director.deploy() == choice,
		"with the choice and its price (%s, %s)" % [order[0][1], order[0][2]])
	m.queue_free()
	await t.process_frame
	# Ready ends it at once, and a scripted run or one with no purse has no deploy
	var m2: Mission = load("res://scenes/mission.tscn").instantiate()
	m2.autostart = false
	m2.mission_id = CrusadeBook.ID
	m2.board = true
	m2.god_night = true
	m2.night_def = func() -> MissionDef: return GodNight.def_for(slot, CrusadeBook.ID, "aldermere")
	t.root.add_child(m2)
	if not m2.is_prewarmed:
		await m2.prewarmed
	var started := []
	m2.clock_started.connect(func() -> void: started.append(true))
	m2.start(PackedStringArray(["smite"]), 7)
	m2.skip_intro()
	m2._unhandled_input(_key(KEY_ENTER))
	t.check(started.size() == 1 and not m2.deploy_open() and not m2.in_intro(), "Enter is Ready: the clock starts at once")
	var def := GodNight.def_for(slot, CrusadeBook.ID, "aldermere")
	t.check(m2._deploy_wanted(def), "a player's night with a purse wants a deploy")
	def.works_faith = -1
	t.check(not m2._deploy_wanted(def), "no god slot (works_faith -1): no deploy")
	def.works_faith = 50
	m2._scripted = true
	t.check(not m2._deploy_wanted(def), "a scripted run (the gate, the bots): no deploy")
	m2._scripted = false
	t.check(not (m2._director is MissionDirector and not (m2._director is CrusadeDirector)) and m2._director.wants_deploy(), "the crusade's director asks for it")
	var plain := MissionDirector.new()
	t.check(not plain.wants_deploy() and plain.deploy_options().is_empty() and plain.deploy_ghosts().is_empty(), "every other director: no deploy")
	m2.queue_free()
	await t.process_frame
	City.use(&"aldermere")


static func _game(t) -> void:
	var path := GodSlot.path(1, FILE)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var s := _slot(120)
	var g := Game.new()
	g.god = s
	g.god_slot = 1
	g.god_base = FILE
	g._in_endless = true
	g.mission_id = CrusadeBook.ID
	g.night_town = "aldermere"
	var d := {"at": "ford", "works": {"stakes": 1, "oil": 2, "barricade": 1}}
	var price := WarDeploy.price(d)
	g._on_deploy_done(d, price)
	t.check(s.faith == 120 and s.in_night == "" and not FileAccess.file_exists(path), "the deploy done, the clock not started: nothing paid, nothing written")
	# leaving during the deploy: nothing paid or forfeited, the town stays besieged
	g._abandon_night()
	var read := GodSlot.read(path)
	t.check(s.faith == 120 and s.crusade_at.has("aldermere") and int(s.crusades.get("aldermere", 0)) == 2 and not FileAccess.file_exists(path),
		"leaving during the deploy: no Faith paid, the crusade still at the gates, the count unchanged, nothing written (%s)" % [read])
	g._on_deploy_done(d, price)
	g._on_clock_started(null)
	read = GodSlot.read(path)
	t.check(price == 46 and s.faith == 74 and s.in_night == CrusadeBook.ID, "the clock starts: 46 Faith paid once (%d left), in_night set" % s.faith)
	t.check(read != null and read.faith == 74 and read.in_night == CrusadeBook.ID and read.deploy_last["aldermere"] == {"at": "ford", "works": {"stakes": 1, "oil": 2, "barricade": 1}},
		"one write holds the paid Faith, in_night and deploy_last")
	g._on_clock_started(null)
	t.check(s.faith == 74, "a second clock start pays nothing more")
	g._abandon_night()
	t.check(s.faith == 74 and s.in_night == "" and int(s.crusades.get("aldermere", 0)) == 3, "abandoning after the clock: lost once, the works not refunded")
	# a run whose def has no purse sends price 0: nothing paid
	var free := _slot(-1)
	var h := Game.new()
	h.god = free
	h.god_slot = 1
	h.god_base = FILE
	h._in_endless = true
	h.mission_id = CrusadeBook.ID
	h.night_town = "aldermere"
	h._on_deploy_done(d, 0)
	h._on_clock_started(null)
	t.check(free.faith == -1 and free.in_night == CrusadeBook.ID, "works_faith -1 pays nothing")
	g.free()
	h.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
