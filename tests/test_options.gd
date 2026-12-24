extends RefCounted
## v0.11.2 Task 3: Settings (its own file), the Options panel (bars, keys, clicks, Esc) and its place on Pause and the title.

const PATH := "user://test_settings.cfg"


static func run(t) -> void:  # (a coroutine)
	var kept := _bus_levels()
	_settings(t)
	await _panel(t)
	await _pause(t)
	_title(t)
	_restore(kept)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))


static func _bus_levels() -> Dictionary:
	var out := {}
	for b in ["Music", "SFX", "UI"]:
		var i := AudioServer.get_bus_index(b)
		if i >= 0:
			out[b] = AudioServer.get_bus_volume_db(i)
	return out


static func _restore(kept: Dictionary) -> void:
	for b: String in kept:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b), float(kept[b]))


static func _bus_db(b: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(b))


static func _settings(t) -> void:
	var s := Settings.new()
	s.music = 0.3
	s.ui = 0.0
	s.save_to(PATH)
	var r := Settings.new().load_from(PATH)
	t.check(is_equal_approx(r.music, 0.3) and r.ui == 0.0 and r.sfx == 1.0, "round trip, defaults for the rest")
	r.apply()
	t.check(is_equal_approx(_bus_db("Music"), linear_to_db(0.3)), "applied to the bus")
	t.check(_bus_db("UI") <= -79.0, "a bar at 0 mutes its bus (%f)" % _bus_db("UI"))
	t.check(Settings.bus_db(0.0) <= -79.0 and is_equal_approx(Settings.bus_db(1.0), 0.0), "0 is silent, 1 is unity")
	t.check(Settings.new().load_from("user://no_such.cfg").music == 1.0, "missing file: defaults")
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("this is [not a config\n[audio\nmusic = = \"\n")
	f.close()
	var bad := Settings.new().load_from(PATH)
	t.check(bad.music == 1.0 and bad.sfx == 1.0 and bad.ui == 1.0, "a damaged file: defaults")
	var cf := ConfigFile.new()
	cf.set_value("audio", "music", 7.5)
	cf.set_value("audio", "sfx", -2.0)
	cf.set_value("audio", "ui", "loud")
	cf.save(PATH)
	var clamped := Settings.new().load_from(PATH)
	t.check(clamped.music == 1.0 and clamped.sfx == 0.0 and clamped.ui == 1.0, "out of range clamps, a word is the default (%f %f %f)"
		% [clamped.music, clamped.sfx, clamped.ui])
	var nan_cf := ConfigFile.new()
	nan_cf.set_value("audio", "music", NAN)
	nan_cf.set_value("audio", "sfx", INF)
	nan_cf.set_value("audio", "ui", -INF)
	nan_cf.save(PATH)
	var nanned := Settings.new().load_from(PATH)
	t.check(nanned.music == 1.0 and nanned.sfx == 1.0 and nanned.ui == 1.0, "nan and inf read from the file are the default (%f %f %f)"
		% [nanned.music, nanned.sfx, nanned.ui])
	var g := Settings.new()
	g.set_level("Music", 0.4)
	g.set_level("SFX", 0.6)
	t.check(g.music == 0.4 and g.level("music") == 0.4 and g.level("SFX") == 0.6 and g.level("UI") == 1.0, "bus names work like keys")
	g.set_level("music", NAN)
	t.check(g.music == 1.0, "set_level with nan: the default")
	g.set_level("sfx", 2.0)
	t.check(g.level("sfx") == 1.0 and g.level("music") == 1.0, "set_level clamps; level reads it back")
	g.set_level("sfx", 0.5)
	t.check(is_equal_approx(_bus_db("SFX"), linear_to_db(0.5)), "set_level applies at once")
	# The zoom-out limit: its own key, round trip, clamped, damage is the default.
	var zs := Settings.new()
	t.check(zs.zoom_out == 0.5 and Settings.new().load_from("user://no_such.cfg").zoom_out == 0.5, "zoom_out defaults to 0.5")
	zs.set_zoom_step(6)
	zs.save_to(PATH)
	t.check(is_equal_approx(Settings.new().load_from(PATH).zoom_out, 0.55), "zoom_out round trips (0.55)")
	for pair in [[0.1, 0.35], [3.0, 0.85], [NAN, 0.5], [INF, 0.5], [-INF, 0.5]]:
		var zcf := ConfigFile.new()
		zcf.set_value("view", "zoom_out", float(pair[0]))
		zcf.save(PATH)
		t.check(is_equal_approx(Settings.new().load_from(PATH).zoom_out, float(pair[1])), "zoom_out %s reads as %s" % [pair[0], pair[1]])
	var zw := ConfigFile.new()
	zw.set_value("view", "zoom_out", "far")
	zw.save(PATH)
	t.check(Settings.new().load_from(PATH).zoom_out == 0.5, "a word is the default")
	# Short transitions (descend transition): [view], off by default, round trips; anything but a bool is the default.
	t.check(not Settings.new().short_transitions and not Settings.new().load_from("user://no_such.cfg").short_transitions,
		"short_transitions defaults to off")
	var st := Settings.new()
	st.short_transitions = true
	st.zoom_out = 0.6
	st.save_to(PATH)
	var st_cf := ConfigFile.new()
	st_cf.load(PATH)
	var st_back := Settings.new().load_from(PATH)
	t.check(st_back.short_transitions and is_equal_approx(st_back.zoom_out, 0.6) and st_cf.get_value("view", "short_transitions", false) == true,
		"short_transitions round trips under [view], beside zoom_out")
	st.short_transitions = false
	st.save_to(PATH)
	t.check(not Settings.new().load_from(PATH).short_transitions, "and back off")
	var sw := ConfigFile.new()
	sw.set_value("view", "short_transitions", "yes")
	sw.save(PATH)
	t.check(not Settings.new().load_from(PATH).short_transitions, "a word is the default (off)")
	Settings.new().apply()  # leaves Mission.zoom_min() at the default for whoever runs next
	# Settings never touch the progress save.
	t.check(Settings.PATH != SaveFile.PATH and Settings.PATH == "user://kak_settings.cfg", "its own file")


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	return e


static func _click(at: Vector2) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	return e


## The Zoom out row (4th): Down reaches it and stops there; Left/Right move 0.05 a step between 0.85 (near) and 0.35 (far); a click picks a step.
static func _zoom_row(t, p: OptionsPanel, s: Settings) -> void:
	p.row = 2
	p._unhandled_input(_key(KEY_DOWN))
	t.check(p.row == 3 and String(OptionsPanel.ROWS[3][0]) == "zoom_out", "Down reaches Zoom out")
	t.check(s.zoom_out == 0.5 and Mission.zoom_min() == 0.5, "it starts at the default, 0.5 (step %d)" % s.zoom_step())
	s.set_zoom_step(0)
	s.apply()
	p._unhandled_input(_key(KEY_LEFT))  # the bar is empty at Near: Left does nothing
	t.check(s.zoom_out == 0.85, "Left at Near stays")
	p._unhandled_input(_key(KEY_RIGHT))
	t.check(is_equal_approx(s.zoom_out, 0.8) and is_equal_approx(Mission.zoom_min(), 0.8), "Right: one step further out, live at once (%f)" % s.zoom_out)
	for i in 14:
		p._unhandled_input(_key(KEY_RIGHT))
	t.check(is_equal_approx(s.zoom_out, 0.35), "and not past 0.35 (%f)" % s.zoom_out)
	var r3 := p.bar_rect(3)
	p._gui_input(_click(r3.position + Vector2(r3.size.x * 0.5, 5.0)))
	t.check(is_equal_approx(s.zoom_out, 0.6) and p.row == 3, "a click at the middle: 0.60 (%f)" % s.zoom_out)
	p._gui_input(_click(r3.position + Vector2(1.0, 5.0)))
	t.check(is_equal_approx(s.zoom_out, 0.85), "a click at the left end: back to 0.85")
	s.zoom_out = Settings.ZOOM_OUT_DEFAULT
	s.apply()
	t.check(Mission.zoom_min() == 0.5, "Mission.zoom_min() is back at the default")
	p.row = 0


## The Short transitions row (5th, the first tick box): Down reaches it; Enter or a click on its row flips it and saves;
## Left/Right do nothing on it; it draws as a box, not a bar.
static func _toggle_row(t, p: OptionsPanel, s: Settings) -> void:
	p.row = 3
	p._unhandled_input(_key(KEY_DOWN))
	t.check(p.row == 4 and String(OptionsPanel.ROWS[4][0]) == "short_transitions" and String(OptionsPanel.ROWS[4][1]) == "Short transitions"
		and OptionsPanel.is_toggle(4) and not OptionsPanel.is_toggle(3), "Down reaches Short transitions, a tick box")
	t.check(not s.short_transitions and not p.ticked(4), "it starts off")
	UiSound.asked.clear()
	p._unhandled_input(_key(KEY_ENTER))
	t.check(s.short_transitions and p.ticked(4) and Settings.new().load_from(PATH).short_transitions, "Enter ticks it and saves")
	t.check(UiSound.asked.back() == &"ui_click", "with a click")
	var before := [s.music, s.sfx, s.ui, s.zoom_out]
	p._unhandled_input(_key(KEY_LEFT))
	p._unhandled_input(_key(KEY_RIGHT))
	p.step(1)
	t.check(s.short_transitions and [s.music, s.sfx, s.ui, s.zoom_out] == before, "Left/Right change nothing on a tick box")
	p.row = 0
	var box := p.box_rect(4)
	p._gui_input(_click(box.get_center()))
	t.check(not s.short_transitions and p.row == 4 and not Settings.new().load_from(PATH).short_transitions,
		"a click on its box unticks it, picks the row and saves")
	var r4 := p.bar_rect(4)
	p._gui_input(_click(Vector2(r4.end.x - 4.0, r4.get_center().y)))
	t.check(s.short_transitions, "a click anywhere on its row ticks it again")
	t.check(box.size.x == box.size.y and box.end == r4.end, "the box is square, at the bars' right end")
	t.check(OptionsPanel.PANEL.position.x + 24.0 + UiTheme.width("Short transitions", UiTheme.SIZE_BODY) + 8.0 <= box.position.x,
		"its label ends well before the box")
	t.check(p.bar_rect(4).end.y + 16.0 <= OptionsPanel.PANEL.end.y - 12.0 - 8.0, "the fifth row clears the footer")
	s.short_transitions = false
	s.save_to(PATH)
	p.row = 0


static func _panel(t) -> void:  # (a coroutine: the tips rows wait a frame for their nodes)
	var s := Settings.new()
	var p := OptionsPanel.new().setup(s, PATH)
	var closed := [0]
	p.closed.connect(func() -> void: closed[0] += 1)
	t.check(p.row == 0 and OptionsPanel.TITLE == "OPTIONS" and OptionsPanel.ROWS.size() == 8, "opens on Music, eight rows")
	p.step(-1)
	t.check(is_equal_approx(s.music, 0.9), "Left on Music: 0.9 (%f)" % s.music)
	p.step(1)
	p.step(1)
	t.check(s.music == 1.0, "and not past full")
	p._unhandled_input(_key(KEY_DOWN))
	p._unhandled_input(_key(KEY_DOWN))
	t.check(p.row == 2, "two Down: Interface")
	p._unhandled_input(_key(KEY_LEFT))
	t.check(is_equal_approx(s.ui, 0.9), "Left on Interface: 0.9")
	for i in 12:
		p.step(-1)
	t.check(s.ui == 0.0, "and not below silence")
	var r1 := p.bar_rect(1)
	p._gui_input(_click(r1.position + Vector2(r1.size.x * 0.5, r1.size.y * 0.5)))
	t.check(is_equal_approx(s.sfx, 0.5) and p.row == 1, "a click at the middle of Sounds: 0.5 (%f)" % s.sfx)
	p._gui_input(_click(r1.position + Vector2(r1.size.x * 0.83, 2.0)))
	t.check(is_equal_approx(s.sfx, 0.8), "snapped to a tenth (%f)" % s.sfx)
	p._gui_input(_click(Vector2(2.0, 2.0)))
	t.check(is_equal_approx(s.sfx, 0.8), "a click away from the bars changes nothing")
	UiSound.asked.clear()
	p.row = 2
	p.step(1)
	t.check(UiSound.asked.back() == &"ui_click", "changing Interface plays ui_click")
	_zoom_row(t, p, s)
	_toggle_row(t, p, s)
	_talk_row(t, p, s)
	await _tips_rows(t, p, s)
	p.row = 1
	p.step(1)
	t.check(UiSound.asked.back() == &"smite_strike", "changing Sounds plays one Smite crack")
	var esc := _key(KEY_ESCAPE)
	p._unhandled_input(esc)
	t.check(closed[0] == 1, "Esc closes once (%d)" % closed[0])
	p._unhandled_input(esc)
	t.check(closed[0] == 1, "a closed panel ignores keys")
	var saved := Settings.new().load_from(PATH)
	t.check(is_equal_approx(saved.sfx, s.sfx) and is_equal_approx(saved.ui, s.ui) and saved.music == 1.0, "closing saved the file to the given path")
	p.free()


static func _pause(t) -> void:  # (a coroutine)
	var pause := PauseMenu.new()
	pause.setup(false, Settings.new(), PATH)
	var rows := []
	for item: Dictionary in pause._menu.items:
		rows.append(String(item.action))
	t.check(rows == ["resume", "options", "info", "restart", "change", "missions"], "Pause rows (%s)" % [rows])
	t.check(String(pause._menu.items[1].label) == "Options", "Options is the second button")
	var emitted: Array[String] = []
	pause.action.connect(func(what: String) -> void: emitted.append(what))
	var rect: Rect2 = pause._menu.rect_of("options")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = rect.get_center()
	pause._on_gui_input(click)
	t.check(emitted.is_empty() and pause.options_open(), "Options opens the panel and emits nothing (%s)" % [emitted])
	pause._unhandled_input(_key(KEY_ESCAPE))
	t.check(emitted.is_empty() and pause.options_open(), "pause ignores Esc while the panel is open")
	pause._panel._unhandled_input(_key(KEY_ESCAPE))
	t.check(emitted.is_empty() and not pause.options_open(), "Esc closes the panel and does not resume (%s)" % [emitted])
	pause._unhandled_input(_key(KEY_ESCAPE))
	t.check(emitted == ["resume"], "Esc again resumes (%s)" % [emitted])
	var camp := PauseMenu.new()
	camp.setup(true, Settings.new(), PATH)
	t.check(String(camp._menu.items[5].action) == "campaign" and camp._menu.items.size() == 6, "in a campaign the last is Campaign")
	camp.free()
	pause.free()
	await _pause_tips_off(t)


static func _title(t) -> void:
	var rows := []
	for a in TitleScreen.ROWS:
		rows.append(String(a))
	t.check(rows == ["endless", "play", "options", "sandbox", "quit"], "Title rows (%s)" % [rows])
	var labels := []
	for l in TitleScreen.LABELS:
		labels.append(String(l))
	t.check(labels == ["Endless Night", "Missions", "Options", "VFX Sandbox", "Quit"], "Title labels (%s)" % [labels])


## The Town talk row (6th, a tick box): on by default, saved under [view] town_talk, and the game follows at once.
static func _talk_row(t, p: OptionsPanel, s: Settings) -> void:
	t.check(String(OptionsPanel.ROWS[5][0]) == "town_talk" and String(OptionsPanel.ROWS[5][1]) == "Town talk" and OptionsPanel.is_toggle(5),
		"Town talk is a tick box after Short transitions")
	t.check(s.town_talk and p.ticked(5), "Town talk starts on")
	p.row = 4
	p._unhandled_input(_key(KEY_DOWN))
	p._unhandled_input(_key(KEY_ENTER))
	var cf := ConfigFile.new()
	cf.load(PATH)
	t.check(p.row == 5 and not s.town_talk and not p.ticked(5) and cf.get_value("view", "town_talk", true) == false,
		"Enter ticks it off and saves [view] town_talk=false")
	t.check(not Settings.live_talk, "and the game follows at once")
	t.check(not Settings.new().load_from(PATH).town_talk, "it is read back")
	p._gui_input(_click(p.box_rect(5).get_center()))
	t.check(s.town_talk and Settings.live_talk and Settings.new().load_from(PATH).town_talk, "a click ticks it on again, at once")
	var w := ConfigFile.new()
	w.set_value("view", "town_talk", "no")
	w.save(PATH)
	t.check(Settings.new().load_from(PATH).town_talk, "anything but a bool reads true")
	t.check(Settings.new().load_from("user://no_such.cfg").town_talk, "and so does a missing file")
	s.save_to(PATH)
	t.check(p.bar_rect(OptionsPanel.ROWS.size() - 1).end.y < OptionsPanel.PANEL.end.y - 12.0 - 8.0, "the last row's bar ends above the footer")
	p.row = 0


## A stub host that counts what Tips tells it (the mission's `tips_off`: a held guided night is let go there).
class StubHost extends Node:
	var offs := 0

	func tips_off() -> void:
		offs += 1

	func tip_god_type() -> String:
		return "ruin"


## The Tips and Show tips again rows (Task 10): the geometry, Tips Off tells Tips, the reset asks first.
static func _tips_rows(t, p: OptionsPanel, s: Settings) -> void:
	var rows := []
	for r in OptionsPanel.ROWS:
		rows.append(String(r[0]))
	t.check(rows.slice(6) == ["tips", "tips_reset"] and String(OptionsPanel.ROWS[6][1]) == "Tips" and String(OptionsPanel.ROWS[7][1]) == "Show tips again"
		and OptionsPanel.is_toggle(6) and OptionsPanel.is_action(7) and not OptionsPanel.is_toggle(7), "Tips is a tick box, Show tips again an action row")
	var inside := true
	for i in OptionsPanel.ROWS.size():
		inside = inside and OptionsPanel.PANEL.encloses(p.bar_rect(i)) and OptionsPanel.PANEL.encloses(p.box_rect(i))
	t.check(inside, "every bar and box is inside the panel")
	var apart := true
	for i in OptionsPanel.ROWS.size() - 1:
		apart = apart and not p.hit_rect(i).intersects(p.hit_rect(i + 1)) and p.hit_rect(i).encloses(p.bar_rect(i))
	t.check(apart, "no click unit belongs to two rows")
	t.check(Rect2(0, 0, 640, 360).encloses(OptionsPanel.PANEL) and OptionsPanel.PANEL == Rect2(120, 42, 400, 276) and OptionsPanel.BAR_TOP == 92.0,
		"the panel fits 640x360")
	var foot_y := OptionsPanel.PANEL.end.y - 12.0
	t.check(p.bar_rect(7).end.y + 8.0 < foot_y - UiTheme.LINE_S * 0.5 and OptionsPanel.PANEL.encloses(Rect2(OptionsPanel.PANEL.position.x + 24.0, foot_y - 10.0,
		UiTheme.width(OptionsPanel.FOOTER, UiTheme.SIZE_SMALL), 12.0)), "the last row clears the footer and the footer is inside the panel")
	t.check(OptionsPanel.PANEL.position.y + 26.0 + 8.0 < p.bar_rect(0).position.y, "the title clears the first row")
	# Tips off: writes [view] tips=false, calls Tips.turn_off() (the stub host sees tips_off()).
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var tips := Tips.new().setup(s, PATH)
	t.root.add_child(tips)
	var host := StubHost.new()
	t.root.add_child(host)
	await t.process_frame
	Tips.screen_ready(host, &"mission")
	p.row = 6
	t.check(s.tips and p.ticked(6), "Tips starts on")
	p._unhandled_input(_key(KEY_ENTER))
	var cf := ConfigFile.new()
	cf.load(PATH)
	t.check(not s.tips and cf.get_value("view", "tips", true) == false and host.offs == 1 and not p.ticked(6),
		"ticking Tips off writes [view] tips=false and tells the host once (%d)" % host.offs)
	p._gui_input(_click(p.box_rect(6).get_center()))
	cf.load(PATH)
	t.check(s.tips and cf.get_value("view", "tips", false) == true and host.offs == 1, "On just sets the flag: no tips_off")
	# Show tips again: Enter asks; No and Esc never reset; Yes does, once.
	var calls := [0]
	p._reset = func() -> void: calls[0] += 1
	p.row = 7
	p._unhandled_input(_key(KEY_ENTER))
	t.check(p.asking() and calls[0] == 0 and not p.ask_yes, "Enter asks first, with No chosen")
	p._unhandled_input(_key(KEY_ENTER))
	t.check(not p.asking() and calls[0] == 0, "Enter on No: nothing reset")
	p._unhandled_input(_key(KEY_ENTER))
	var closed_before := p.is_open()
	p._unhandled_input(_key(KEY_ESCAPE))
	t.check(not p.asking() and calls[0] == 0 and closed_before and p.is_open(), "Esc answers No and leaves the panel open")
	p._gui_input(_click(p.bar_rect(7).get_center()))
	t.check(p.asking(), "a click on the row asks too")
	p._gui_input(_click(p.no_rect().get_center()))
	t.check(not p.asking() and calls[0] == 0, "a click on No: nothing reset")
	p._unhandled_input(_key(KEY_ENTER))
	p._unhandled_input(_key(KEY_LEFT))
	t.check(p.ask_yes, "Left/Right move between No and Yes")
	p._unhandled_input(_key(KEY_ENTER))
	t.check(not p.asking() and calls[0] == 1, "Enter on Yes resets once")
	p._gui_input(_click(p.bar_rect(7).get_center()))
	p._gui_input(_click(p.yes_rect().get_center()))
	t.check(not p.asking() and calls[0] == 2, "a click on Yes resets")
	t.check(OptionsPanel.PANEL.position.x + 24.0 + UiTheme.width("Show tips again", UiTheme.SIZE_BODY) + 2.0 <= p.bar_rect(7).position.x, "the row's label ends before the bar column (the question starts ASK_PAD in)")
	t.check(p.no_rect().end.x < p.yes_rect().position.x and OptionsPanel.PANEL.encloses(p.yes_rect()) and OptionsPanel.PANEL.encloses(p.no_rect()), "Yes and No sit inside the panel")
	t.check(p.bar_rect(7).position.x + OptionsPanel.ASK_PAD + UiTheme.width(OptionsPanel.ASK, UiTheme.SIZE_SMALL) + 6.0 <= p.no_rect().position.x, "the question ends before the No box")
	host.free()
	tips.free()
	Tips.reset()
	s.tips = true
	s.save_to(PATH)
	p.row = 0


## F8: Tips Off from the pause menu's Options reaches the host (a held guided night is let go), and Yes there resets through Game's callable.
static func _pause_tips_off(t) -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	var s := Settings.new()
	var tips := Tips.new().setup(s, PATH)
	t.root.add_child(tips)
	var host := StubHost.new()
	t.root.add_child(host)
	await t.process_frame
	Tips.screen_ready(host, &"mission")
	var calls := [0]
	var pause := PauseMenu.new()
	t.root.add_child(pause)
	pause.setup(false, s, PATH, false, false, false, func() -> void: calls[0] += 1)
	pause._open_options()
	var panel: OptionsPanel = pause._panel
	panel.row = 6
	panel._unhandled_input(_key(KEY_ENTER))
	t.check(not s.tips and host.offs == 1, "the pause menu's Options: Tips Off tells the host (%d)" % host.offs)
	panel.row = 7
	panel._unhandled_input(_key(KEY_ENTER))
	panel._unhandled_input(_key(KEY_Y))
	t.check(calls[0] == 1, "and Yes there calls the reset Game passed")
	pause.free()
	host.free()
	tips.free()
	Tips.reset()
