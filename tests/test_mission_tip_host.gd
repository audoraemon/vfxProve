extends RefCounted
## The mission as a tutorial host (Task 6): the person marks the cards point at (a freed or dead one is no mark), the watchman target that follows the
## relay, the freeze and its rule against the pause, Mission Info and the legend, the clock and the blockers, the night that gets tips (F19), the
## conditions of the action cards, and the click that closes a card casting nothing (Review Focus 1). The world is the one test_tip_rects builds the
## cards' targets in: a Warning (or another night) with a real HUD under a Mission that holds just what the host contract touches.

const SETTINGS := "user://test_mission_tip_host_settings.cfg"
## A god's tier 1 keys and its neighbours': a loadout with pages for the ability bar.
const TYPE := "ruin"


## A HUD whose camera is a transform the test sets (look()): a headless viewport takes no canvas transform.
class CamHud extends Hud:
	var xf := Transform2D.IDENTITY

	func _world_xf() -> Transform2D:
		return xf


## The keys of a night with a page for every god's type: each type's tier 1 keys, the own type's first (the bar has six pages).
static func god_loadout() -> PackedStringArray:
	var keys := GodTree.keys_for(TYPE, 1)
	for type: String in GodTree.RING:
		if type != TYPE:
			keys.append_array(GodTree.keys_for(type, 1))
	return keys


## A night in a world with a real HUD (on a holder `view` big), under a Mission stub (`_hud`, `_rules`, `_crowd`, `_director`, `_aim`, `_bf` with a camera).
## `def` null: The Warning on the board. `loadout` empty: the def's own (no bar); else the Might gauge and its bar.
static func world(t, view: Vector2, def: MissionDef = null, loadout := PackedStringArray(), with_wishes := true) -> Dictionary:
	UiScale.set_test_area(Vector2i(view))
	if def == null:
		def = TierBook.board("warning")
	def.god_type = TYPE
	var env := EnvironmentField.new()
	var town := Town.new()
	town.build(env)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = TownLayout.MAP
	var node := Node2D.new()
	var crowd := Crowd.new().setup(field, env, town, grid, node, 5)
	crowd.profile = def.response_profile(ResponseProfile.DEFAULT)
	crowd.spawn()
	var rules := Rules.new().setup(loadout if not loadout.is_empty() else def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_s: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	if not loadout.is_empty():
		rules.might = MightPool.make(20)
	var own := StarfallDirector.variety != null
	if not own:
		StarfallDirector.variety = NightVariety.fixed([0, 0, 0, 0])
	var director := def.make_director().setup(rules, crowd, town, null)
	if not own:
		StarfallDirector.variety = null
	rules.director = director
	var descent: Descent = null
	if with_wishes:
		descent = Descent.new().setup(def, 7)
		descent.forced_mission_wishes = [WishPool.find("family"), WishPool.find("bailiff")]
		descent.attach(rules, director)
	var core := {"rules": rules, "crowd": crowd, "town": town, "d": director, "descent": descent, "def": def, "world": node, "field": field,
		"free": func() -> void:
			if descent != null:
				descent.release()
			rules.teardown()
			rules.free()
			crowd.clear()
			field.clear()
			field.free()
			env.clear()
			env.free()
			town.free()
			crowd.free()
			node.free()}
	return attach(t, core, view)


## A HUD and a Mission stub round a built world `core` ({rules, crowd, town, d, def, world, free}: the cube tests' world fits too).
static func attach(t, core: Dictionary, view: Vector2) -> Dictionary:
	UiScale.set_test_area(Vector2i(view))
	var rules: Rules = core.rules
	var crowd: Crowd = core.crowd
	var aim := Targeting.new()
	var holder := Control.new()
	holder.size = view
	t.root.add_child(holder)
	var hud := CamHud.new()
	hud.bar_type = TYPE
	holder.add_child(hud)
	hud.setup(rules, crowd, core.town, aim)
	hud.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hud.size = view
	hud.intro = false
	var m := Mission.new()
	m._hud = hud
	m._rules = rules
	m._crowd = crowd
	m._director = core.d
	m._aim = aim
	m._def = core.def
	m._bf = Battlefield.new()
	m._bf.camera = CameraShake.new()
	m._bf.hud_layer = CanvasLayer.new()
	m.god_night = true
	m.mission_id = (core.def as MissionDef).id
	var out := core.duplicate()
	out.merge({"m": m, "hud": hud, "aim": aim, "holder": holder, "view": view})
	return out


static func done(_t, s: Dictionary) -> void:
	var m: Mission = s.m
	if m.legend_open():
		m._legend.close()
	if m.info_open():
		m._info.close()
	(s.holder as Node).free()  # the HUD with it
	(s.free as Callable).call()
	(s.aim as Node).free()
	m._bf.camera.free()
	m._bf.hud_layer.free()
	m._bf.free()
	m.free()
	UiScale.clear_test_area()


## The mission's seconds: the crowd, then the rules (which step the director).
static func step(s: Dictionary, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		(s.crowd as Crowd).advance(0.05)
		(s.rules as Rules).advance(0.05)


## The camera over ground point `at` (the world viewport's canvas transform centres it on the HUD's view).
static func look(t, s: Dictionary, at: Vector2) -> void:
	(s.hud as CamHud).xf = Transform2D(0.0, (s.view as Vector2) * 0.5 - Iso.ground_to_screen(at))


static func _person(at: Vector2, alive := true) -> Person:
	var p := Person.new()
	p.ground_pos = at
	p.state = DummyEnemy.State.WANDER if alive else DummyEnemy.State.DEAD
	return p


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	return e


static func _click(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	return e


## A runner with no overlay (a card is "up" as far as Tips counts), the open god none.
static func _tips(t, overlay: TipOverlay = null) -> Tips:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	var tips := Tips.new().setup(Settings.new(), SETTINGS, overlay)
	t.root.add_child(tips)
	if overlay != null:
		t.root.add_child(overlay)
	return tips


static func _gone(tips: Tips, overlay: TipOverlay = null) -> void:
	if overlay != null:
		overlay.free()
	tips.free()
	Tips.reset()


static func run(t) -> void:
	Tips.reset()
	await t.process_frame  # the root is in the tree from the first frame: a node added before it has no _enter_tree yet
	_marks(t)
	_relay(t)
	_freeze(t)
	_info_keeps_frozen(t)
	_clock_and_blockers(t)
	_hosts(t)
	_conditions(t)
	await _real_click(t)
	await _stale_hud(t)
	UiScale.clear_test_area()
	Tips.reset()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


## Review Focus 2: a mark is Rect2() for nothing, a freed or dead person, one off screen; a live one in view has a box inside the view.
static func _marks(t) -> void:
	var s := world(t, Vector2(640.0, 360.0))
	var hud: Hud = s.hud
	var view := Rect2(Vector2.ZERO, s.view)
	look(t, s, Vector2(10.0, 10.0))
	var live := _person(Vector2(10.0, 10.0))
	var box := hud.mark_rect(live)
	t.check(box.has_area() and view.encloses(box), "mark_rect: a living person in view has a box inside the view (%s)" % [box])
	t.check(hud.mark_rect(null) == Rect2(), "mark_rect: null is Rect2()")
	var dead := _person(Vector2(10.0, 10.0), false)
	t.check(hud.mark_rect(dead) == Rect2(), "mark_rect: a dead person is no mark")
	look(t, s, Vector2(400.0, 400.0))
	t.check(hud.mark_rect(live) == Rect2(), "mark_rect: a person off screen is no mark")
	var gone := _person(Vector2(10.0, 10.0))
	var as_variant: Variant = gone
	gone.free()
	t.check(hud.mark_rect(as_variant) == Rect2(), "mark_rect: a freed person is Rect2(), no error")
	t.check(hud.mark_rect(42) == Rect2() and hud.mark_rect(Node.new()) == Rect2(), "mark_rect: anything that is not a person is Rect2()")
	live.free()
	dead.free()
	done(t, s)


## The watchman target: at his post, then the carrier after a set-off, then the witness after a seen kill; Rect2() once he is freed.
static func _relay(t) -> void:
	var s := world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var hud: Hud = s.hud
	var d: StarfallDirector = s.d
	var crowd: Crowd = s.crowd
	step(s, StarfallDirector.OMEN_AT + WarningDirector.STARE)
	var star := d.stars[0]
	var man: Person = star.messenger
	t.check(d.at_post(0) and m._tip_watchman() == man, "watchman: while he holds his post the target is star 0's watchman")
	look(t, s, man.ground_pos)
	t.check(m.tip_rect(&"watchman") == hud.mark_rect(man) and m.tip_rect(&"watchman").has_area() and m.tip_rect(&"watchman_out") == m.tip_rect(&"watchman"),
		"watchman: his rect is his mark (and watchman_out is the same)")
	star.set_off()
	step(s, 0.3)
	t.check(not d.at_post(0) and d.running() == star and m._tip_watchman() == man, "watchman: set off, the live carrier is still him")
	var witness: Person = null
	for p in crowd.citizens:
		if p != man and p != crowd.bell.keeper and p.profile != null and p.profile.role == CitizenProfile.Role.RESIDENT:
			witness = p
			break
	for group: Array[Person] in [crowd.citizens, crowd.soldiers]:
		for p in group:
			if is_instance_valid(p) and p != man and p != witness and p.ground_pos.distance_to(man.ground_pos) <= 3.0:
				p.ground_pos = man.ground_pos + Vector2(12.0, 12.0)
	witness.ground_pos = man.ground_pos + Vector2(1.0, 0.0)
	(s.field as EnemyField).kill(man, &"doom", man.ground_pos)
	step(s, 0.1)
	t.check(star.messenger == witness and m._tip_watchman() == witness, "watchman: after a seen kill the target is the witness who carries it on")
	look(t, s, witness.ground_pos)
	t.check(m.tip_rect(&"watchman") == hud.mark_rect(witness) and m.tip_rect(&"watchman").has_area(), "watchman: the target follows the relay's carrier")
	var freed: Variant = witness
	crowd._field.kill(witness, &"fire")
	crowd._field.remove(witness)
	crowd.citizens.erase(witness)
	witness.free()
	t.check(not is_instance_valid(freed) and m.tip_rect(&"watchman") == Rect2(), "watchman: a freed carrier is Rect2(), no error")
	done(t, s)


static func _frozen(m: Mission) -> bool:
	return m.process_mode == Node.PROCESS_MODE_DISABLED


## tip_freeze: on freezes; off lets go unless the pause, Mission Info or the legend still hold the night.
static func _freeze(t) -> void:
	var s := world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	m.tip_freeze(true, false)
	t.check(_frozen(m), "freeze: an explain card up freezes the night")
	m.tip_freeze(false, true)
	t.check(_frozen(m), "freeze: closed over the pause menu, the night stays frozen")
	m.tip_freeze(false, false)
	t.check(not _frozen(m), "freeze: closed with nothing else holding it, the night runs")
	m.tip_freeze(true, false)
	m.open_legend()
	t.check(m.legend_open(), "freeze: the legend opens (its own freeze)")
	m.tip_freeze(false, false)
	t.check(_frozen(m), "freeze: closed with the legend open, the night stays frozen")
	m._legend.close()
	t.check(not _frozen(m), "freeze: the legend's close lets go with no card up")
	m.tip_freeze(true, false)
	m.open_info()
	m.tip_freeze(false, false)
	t.check(m.info_open() and _frozen(m), "freeze: closed with Mission Info open, the night stays frozen")
	m._info.close()
	t.check(not _frozen(m), "freeze: Mission Info's close lets go with no card up")
	done(t, s)


## Closing Mission Info or the legend while an explain card is up keeps the night frozen; the card's own close then lets go.
static func _info_keeps_frozen(t) -> void:
	var s := world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var tips := _tips(t)
	Tips.screen_ready(m, &"mission")
	Tips.event(&"intro_done")
	tips.advance(0.1)
	t.check(Tips.current() == &"m_goal" and m._tip_explain_up() and _frozen(m), "info: the goal card is up and holds the night")
	m.open_info()
	t.check(m.info_open(), "info: Mission Info opens over the card")
	m._info.close()
	t.check(not m.info_open() and _frozen(m), "info: closing Mission Info with the card up keeps the night frozen")
	m.open_legend()
	m._legend.close()
	t.check(not m.legend_open() and _frozen(m), "info: closing the legend with the card up keeps the night frozen")
	Tips.next()
	t.check(Tips.current() == &"m_task" or Tips.current() == &"", "info: the card closes")
	tips.advance(0.1)
	Tips.next()
	tips.advance(0.1)
	Tips.next()
	tips.advance(0.1)
	t.check(Tips.current() == &"" and not _frozen(m), "info: with every card closed the night runs again")
	_gone(tips)
	done(t, s)


static func _clock_and_blockers(t) -> void:
	var s := world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var hud: Hud = s.hud
	var rules: Rules = s.rules
	rules.time_left = 123.0
	t.check(is_equal_approx(m.tip_clock(), 123.0), "clock: tip_clock reads time_left")
	rules.free_play = true
	t.check(m.tip_clock() == INF, "clock: no clock in a free-play night is INF")
	rules.free_play = false
	t.check(not m.tips_blocked(), "blockers: nothing blocks a quiet night")
	m._intro_left = 1.5
	t.check(m.tips_blocked(), "blockers: blocked while the intro runs")
	m._intro_left = 0.0
	hud.push_banner("A STAR FALLS")
	t.check(hud.banner_up() and m.tips_blocked(), "blockers: blocked while a banner is up")
	hud.drop_banners()
	t.check(not m.tips_blocked(), "blockers: a dropped banner lets go")
	m.open_info()
	t.check(m.tips_blocked(), "blockers: blocked while Mission Info is open")
	m._info.close()
	m.open_legend()
	t.check(m.tips_blocked(), "blockers: blocked while the legend is open")
	m._legend.close()
	m._ending = true
	t.check(m.tips_blocked(), "blockers: blocked in the ending")
	m._ending = false
	m.ui_hidden = true
	t.check(m.tips_blocked(), "blockers: blocked while the interface is hidden")
	m.ui_hidden = false
	var alert := ThreatAlert.new()
	m._alert = alert
	alert.state = ThreatAlert.State.CARD
	alert.visible = true
	t.check(alert.card_shown() and m.tips_blocked(), "blockers: blocked while the loss warning's card is up")
	m._alert = null
	alert.free()
	t.check(m.tip_god_type() == TYPE, "god type: a god night reads the def's god type")
	m.god_night = false
	t.check(m.tip_god_type() == "", "god type: off a god night it is empty")
	done(t, s)


## F19: a god's night gets a host; the Crusade War and the nights with no god (the DEV board, the Sandbox, the test Board) get none.
static func _hosts(t) -> void:
	t.check(Mission.tips_wanted(true, "warning") and not Mission.tips_wanted(false, "warning") and not Mission.tips_wanted(true, CrusadeBook.ID),
		"hosts: tips_wanted is a god night that is not the Crusade War")
	var s := world(t, Vector2(640.0, 360.0))
	var m: Mission = s.m
	var tips := _tips(t)
	m.god_night = false
	m._tips_ready()
	t.check(tips._host == null and tips._queue.is_empty(), "hosts: a night with no god registers no host and raises nothing")
	m.god_night = true
	m.mission_id = CrusadeBook.ID
	m._tips_ready()
	t.check(tips._host == null, "hosts: a Crusade night registers no host")
	m.mission_id = "warning"
	m._tips_ready()
	t.check(tips._host == m and tips._screen == &"mission" and tips._queue.has(&"m_goal"), "hosts: a god's night is the mission host and raises its intro cards (%s)" % [tips._queue])
	m._tips_ready()
	t.check(tips._host == m and tips._queue.has(&"m_goal"), "hosts: a second intro's end changes nothing")
	Tips.screen_gone(m)
	t.check(tips._host == null, "hosts: screen_gone lets the host go")
	m._director = CubeDirector.new()
	m._tips_ready()
	t.check(tips._host == m and tips._screen == &"cube", "hosts: a CubeDirector makes it the cube host")
	Tips.screen_gone(m)
	m._director = s.d
	m.tree_exiting.emit()
	_gone(tips)
	done(t, s)


static func _conditions(t) -> void:
	var s := world(t, Vector2(640.0, 360.0), null, god_loadout())
	var m: Mission = s.m
	var hud: Hud = s.hud
	var rules: Rules = s.rules
	var aim: Targeting = s.aim
	var d: StarfallDirector = s.d
	var cam: CameraShake = m._bf.camera
	step(s, 0.2)
	# camera_moved: CAM_PAN ground units since the card showed.
	cam.position = Iso.ground_to_screen(Vector2(5.0, 5.0))
	m.tip_shown(&"m_tags")
	t.check(not m.tip_done(&"camera_moved"), "camera_moved: not before the camera moves")
	cam.position = Iso.ground_to_screen(Vector2(5.0 + Mission.CAM_PAN * 0.5, 5.0))
	t.check(not m.tip_done(&"camera_moved"), "camera_moved: not for half the pan")
	cam.position = Iso.ground_to_screen(Vector2(5.0 + Mission.CAM_PAN + 0.1, 5.0))
	t.check(m.tip_done(&"camera_moved"), "camera_moved: after CAM_PAN ground units")
	# bar_open: Ctrl opens the bar.
	t.check(hud.bar != null and not hud.bar.open and not m.tip_done(&"bar_open"), "bar_open: not while the bar is a strip")
	hud.bar.toggle()
	t.check(hud.bar.open and m.tip_done(&"bar_open"), "bar_open: once it is open")
	# armed / armed:<key>.
	t.check(not m.tip_done(&"armed") and not m.tip_done(StringName("armed:" + rules.key(1))), "armed: nothing picked")
	aim.slot = 1
	t.check(m.tip_done(&"armed") and m.tip_done(StringName("armed:" + rules.key(1))) and not m.tip_done(StringName("armed:" + rules.key(0))) and not m.tip_done(&"armed:nothing"),
		"armed: any picked slot; armed:<key> only that key's slot")
	aim.slot = -1
	# main_done.
	t.check(not m.tip_done(&"main_done"), "main_done: not before the objective is done")
	rules.main_done = true
	t.check(m.tip_done(&"main_done"), "main_done: once the rules say so")
	rules.main_done = false
	t.check(not m.tip_done(&"gate_set") and not m.tip_done(&"nonsense"), "an unknown condition and gate_set off the Cube are false")
	# watchman_seen on a Warning: the zoom changed since the card showed and he is in view.
	step(s, 1.0)
	var man: Person = d.watchman(0)
	look(t, s, man.ground_pos)
	cam.zoom_to(0.85)
	m.tip_shown(&"m_camera")
	t.check(not m.tip_done(&"watchman_seen"), "watchman_seen: not while the zoom is as it was")
	cam.zoom_to(1.2)
	t.check(m.tip_done(&"watchman_seen"), "watchman_seen: the zoom changed and the watchman is in view")
	look(t, s, man.ground_pos + Vector2(300.0, 300.0))
	t.check(not m.tip_done(&"watchman_seen"), "watchman_seen: not with him off screen")
	done(t, s)
	# On a night that is not a Warning: the nearest tag.
	var lj := world(t, Vector2(640.0, 360.0), MissionBook.last_judgement(), PackedStringArray(), false)
	var lm: Mission = lj.m
	var lcam: CameraShake = lm._bf.camera
	var tag: MapTag = null
	for tg in (lj.hud as Hud).all_tags():
		if tg.valid() and not tg.edge:
			tag = tg
			break
	t.check(tag != null and not (lm._director is StarfallDirector), "watchman_seen: a night that is not a Warning has a tag to find")
	if tag != null:
		look(t, lj, tag.at)
		lcam.zoom_to(0.85)
		lm.tip_shown(&"m_camera")
		t.check(not lm.tip_done(&"watchman_seen"), "watchman_seen (no Warning): not while the zoom is as it was")
		lcam.zoom_to(1.2)
		t.check(lm.tip_done(&"watchman_seen"), "watchman_seen (no Warning): the zoom changed and the nearest tag is in view")
		look(t, lj, tag.at + Vector2(400.0, 400.0))
		t.check(not lm.tip_done(&"watchman_seen"), "watchman_seen (no Warning): not with no tag in view")
	done(t, lj)


## A real night as Game builds a god's: a started Mission (the god's night, its keys), in the tree.
static func _start(t, god: GodSlot, id: String) -> Mission:
	City.use(&"aldermere")
	var m: Mission = load("res://scenes/mission.tscn").instantiate()
	m.autostart = false
	m.mission_id = id
	m.board = true
	m.god_night = true
	m.night_def = func() -> MissionDef: return GodNight.def_for(god, id)
	m.levels = god.learned.duplicate()
	m.wish_seed = GodNight.wish_seed(god, id)
	m.restart_locked = true
	t.root.add_child(m)
	if not m.is_prewarmed:
		await m.prewarmed
	m.start(GodNight.night_loadout(god), 7)
	return m


## Review Focus 1: the click that closes an explain card casts nothing, and the press that does start a cast still casts.
static func _real_click(t) -> void:
	var god := GodSlot.make(1, TYPE, 5)
	for k in GodTree.keys_for(TYPE, 2):
		god.learned[k] = 1
	var overlay := TipOverlay.new()
	var tips := _tips(t, overlay)
	await t.process_frame
	var m: Mission = await _start(t, god, "warning")
	var casts: Array[int] = []
	m._rules.cast_made.connect(func(slot: int, _key: String, _at: Vector2) -> void: casts.append(slot))
	m.skip_intro()
	m._hud.drop_banners()
	tips.advance(0.1)
	t.check(Tips.current() == &"m_goal" and overlay.is_up() and m._tip_explain_up(), "click: the goal card is up on the real night (%s)" % [Tips.current()])
	m.focus_slot(0)
	overlay.advance(1.0)  # a press during the opening only finishes it: let the card be open
	var next: Rect2 = overlay._buttons()[0]
	t.check(next.has_area(), "click: the card has its Next button")
	var pos := next.get_center()
	t.check(overlay.handle(_click(pos, true)) and Tips.current() != &"m_goal" and Tips.seen(&"m_goal"), "click: the click on Next is the overlay's and closes the card")
	t.check(overlay.handle(_click(pos, true)), "click: a second press in the closing frame is eaten too")
	m._unhandled_input(_click(pos, false))  # the town would see the release if the overlay let it through
	t.check(overlay.handle(_click(pos, false)) and casts.is_empty() and not m._pressing, "click: the release of the click that closed the card casts nothing (%s)" % [casts])
	# Control: a press and a release the town does see cast the focused power.
	m.focus_slot(0)
	m._unhandled_input(_click(Vector2(320.0, 200.0), true))
	t.check(m._pressing, "click control: a press with no card up is the town's")
	m._unhandled_input(_click(Vector2(320.0, 200.0), false))
	t.check(not m._pressing and casts == [0], "click control: its release casts the focused power (%s)" % [casts])
	m.queue_free()
	await t.process_frame
	_gone(tips, overlay)


## A skipped intro opens the goal card in the frame the intro lands, before the HUD has had a frame: the frozen HUD must still show the play picture
## (the objectives plate under the hole), not the intro's last drawing. Every CanvasItem the freeze disables is queued for a redraw.
static func _stale_hud(t) -> void:
	var god := GodSlot.make(1, TYPE, 5)
	for k in GodTree.keys_for(TYPE, 2):
		god.learned[k] = 1
	var overlay := TipOverlay.new()
	var tips := _tips(t, overlay)
	await t.process_frame
	var m: Mission = await _start(t, god, "warning")
	for i in 3:
		await t.process_frame
	t.check(m._hud.intro, "stale HUD: the night opens in its intro (%s)" % [m._hud.intro])
	var drew: Array[bool] = []
	m._hud.draw.connect(func() -> void: drew.append(m._hud.intro))
	m.skip_intro()
	m._hud.drop_banners()
	tips.advance(0.1)  # in the same frame, before the HUD's process: the card opens and the night freezes
	t.check(Tips.current() == &"m_goal" and _frozen(m) and not m._hud.intro, "stale HUD: the goal card is up and the night frozen in the landing frame (%s)" % [Tips.current()])
	await t.process_frame
	await t.process_frame
	t.check(not drew.is_empty() and not drew.back(), "stale HUD: the frozen HUD drew the play picture, not the intro (draws %s)" % [drew])
	m.queue_free()
	await t.process_frame
	_gone(tips, overlay)
