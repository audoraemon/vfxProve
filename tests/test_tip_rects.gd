extends RefCounted
## The tutorial's screen hooks A (Task 4): the slot select, god select, Chamber, World Map and Prepare answer the host contract. For every TipBook card
## of these screens, in the state its trigger needs, tip_rect(target) has area and lies inside the design frame; the events the screens raise
## really show their cards (a real Tips node, no overlay); the rect maps to the overlay by the frame's scale and offset; and a Game built
## headless has no Tips and no TipOverlay (F16).

const SETTINGS := "user://test_tip_rects_settings.cfg"
const BASE := "user://test_tip_rects_god_"
const DESIGN := Rect2(Vector2.ZERO, Vector2(640.0, 360.0))
const Host := preload("res://tests/test_mission_tip_host.gd")
const CubeKit := preload("res://tests/test_cube_director.gd")


static func run(t) -> void:
	Tips.reset()
	GodTree.dev_fill = true
	GodChamber.transitions = false
	UiScale.set_test_area(Vector2i(640, 360))
	await _slots(t)
	await _god_select(t)
	await _chamber(t)
	await _world(t)
	await _prepare(t)
	await _results(t)
	await _tree(t)
	await _faith(t)
	await _mapping(t)
	_game(t)
	await _mission(t)
	await _cube(t)
	UiScale.clear_test_area()
	GodTree.dev_fill = false
	Tips.reset()
	for n in range(1, GodSlot.COUNT + 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GodSlot.path(n, BASE)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))


static func _root(t) -> Node:
	return t.root


## A Tips node on the tree (no overlay: a card is "up" as far as Tips counts), the open god `god`.
static func _tips(t, god: GodSlot) -> Tips:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	var tips := Tips.new().setup(Settings.new(), SETTINGS)
	t.root.add_child(tips)
	await t.process_frame
	Tips.set_god(god, func() -> void: pass)
	return tips


## Steps the runner and closes every card that comes up; returns the cards shown, in order.
static func _drain(tips: Tips) -> Array[StringName]:
	for i in 60:
		tips.advance(0.1)
		if Tips.current() != &"":
			Tips.next()
	return Tips.history()


static func _cards_have_rects(t, host: Node, screen: StringName, skip: Array, what: String) -> void:
	for c: Dictionary in TipBook.for_screen(screen):
		if c.target == &"" or skip.has(c.id):
			continue
		var r: Rect2 = host.call("tip_rect", c.target)
		t.check(r.has_area() and DESIGN.encloses(r), "%s: %s (%s) has a rect inside the design frame (%s)" % [what, c.id, c.target, r])


static func _slots(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var tips := await _tips(t, god)
	var screen := SlotScreen.new()
	t.root.add_child(screen)
	screen.setup(BASE)
	_cards_have_rects(t, screen, &"slots", [], "slots")
	t.check(screen.tip_rect(&"new_slot") == screen.button_rect(0, "new") and screen.tip_canvas() == screen._ui, "slots: new_slot is the first empty slot's New button, on the design frame")
	t.check(screen.tip_rect(&"nope") == Rect2(), "slots: an unknown target is Rect2()")
	var seen := _drain(tips)
	t.check(seen == [&"slots_new"], "slots: the first card shows on opening (%s)" % [seen])
	# A filled first slot: the first empty one is the target.
	GodSlot.make(1, "ruin", 5).write(GodSlot.path(1, BASE))
	t.check(screen.tip_rect(&"new_slot") == screen.button_rect(1, "new"), "slots: with slot 1 filled the target moves to slot 2's New")
	for n in range(1, GodSlot.COUNT + 1):
		GodSlot.make(n, "ruin", 5).write(GodSlot.path(n, BASE))
	t.check(screen.tip_rect(&"new_slot") == Rect2(), "slots: with every slot filled there is no target")
	for n in range(1, GodSlot.COUNT + 1):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GodSlot.path(n, BASE)))
	screen.free()
	t.check(Tips.history() == [&"slots_new"] and Tips.current() == &"", "slots: freeing the screen leaves the runner quiet")
	tips.free()
	Tips.reset()


static func _god_select(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var tips := await _tips(t, god)
	var screen := GodSelectScreen.new()
	t.root.add_child(screen)
	screen.setup()
	_cards_have_rects(t, screen, &"god_select", [], "god select")
	var ring := screen.tip_rect(&"ring")
	var all := true
	for i in GodTree.RING.size():
		all = all and ring.encloses(GodSelectScreen.ring_rect(i))
	t.check(all and screen.tip_rect(&"detail") == GodSelectScreen.INFO_RECT and screen.tip_canvas() == screen._ui, "god select: ring holds the six statues, detail is the info panel")
	var seen := _drain(tips)
	t.check(seen == [&"god_ring", &"god_type"], "god select: both cards show, ring first (%s)" % [seen])
	screen.free()
	tips.free()
	Tips.reset()


## A god with a point, Faith, a lit Rite Door and Notice 60.
static func _ready_god() -> GodSlot:
	var god := GodSlot.make(1, "ruin", 7)
	god.level = 10
	god.divine_power = god.need()
	god.points = 2
	god.faith = 900
	god.notice = 60
	return god


static func _chamber(t) -> void:
	var god := _ready_god()
	var tips := await _tips(t, god)
	var ch := GodChamber.new()
	t.root.add_child(ch)
	ch.setup(god, "", false, "")
	t.check(ch.status.faith_affordable() and ch.status.awaken_shown() and not ch.status.awaken_dim(), "chamber: the test god has Faith to spend and a lit door")
	_cards_have_rects(t, ch, &"chamber", [], "chamber")
	t.check(ch.tip_canvas() == ch._ui and ch.tip_rect(&"bar") == ch.bar_rect() and ch.tip_rect(&"notice") == ch.bar_parts().notice
		and ch.tip_rect(&"station:tree") == ch.menu_rect("tree") and ch.tip_rect(&"station:nope") == Rect2(), "chamber: bar, notice and station:<k> are the screen's own rects")
	var seen := _drain(tips)
	for id: StringName in [&"ch_room", &"ch_bar", &"ch_table", &"ch_tree", &"ch_faith", &"ch_door", &"ch_notice"]:
		t.check(seen.has(id), "chamber: %s shows (%s)" % [id, seen])
	t.check(seen.size() == 7, "chamber: exactly the seven cards (%s)" % [seen])
	ch.free()
	tips.free()
	Tips.reset()
	# A quiet god: only the three enter cards.
	var plain := GodSlot.make(1, "ruin", 7)
	tips = await _tips(t, plain)
	ch = GodChamber.new()
	t.root.add_child(ch)
	ch.setup(plain, "", false, "")
	seen = _drain(tips)
	t.check(seen == [&"ch_room", &"ch_bar", &"ch_table"], "chamber: a god with no point, Faith, door or Notice sees the three enter cards (%s)" % [seen])
	ch.free()
	tips.free()
	Tips.reset()


static func _world_slot() -> GodSlot:
	var god := GodSlot.make(1, "ruin", 7)
	god.tier = 2
	return god


static func _world(t) -> void:
	var god := _world_slot()
	var tips := await _tips(t, god)
	var map := WorldMap.new()
	t.root.add_child(map)
	map.setup(god)
	var n := 0
	t.check(map.tip_rect(&"first_card") == Rect2() and map.tip_rect(&"card_pay") == Rect2() and map.tip_rect(&"tier_mark") == Rect2(), "world: with the fan shut there are no card rects")
	var seen0 := _drain(tips)
	t.check(seen0.is_empty(), "world: nothing shows before the fan opens (%s)" % [seen0])
	map.open_fan()
	n = map.cards.size()
	t.check(n == 2 and map.tip_canvas() == map._ui, "world: a tier 2 god deals two cards")
	t.check(map.tip_rect(&"first_card") == WorldMap.card_rect(0, n) and map.tip_rect(&"card_pay") == Rect2(), "world: first_card is card 0's front; card_pay waits for a flip")
	var tier2 := -1
	for i in n:
		if tier2 < 0 and map.cards[i].tier >= 2:
			tier2 = i
	t.check(tier2 >= 0 and map.tip_rect(&"tier_mark") == map.card_badge_rect(tier2, n), "world: tier_mark is the first Tier 2 card's badge (card %d)" % tier2)
	t.check(WorldMap.card_rect(tier2, n).encloses(map.card_badge_rect(tier2, n)), "world: the badge lies on its card")
	var seen := _drain(tips)
	t.check(seen == [&"wm_card", &"wm_tier"], "world: fan_open shows the card, and first_tier2_card the badge (%s)" % [seen])
	map.flip(0)
	t.check(map.tip_rect(&"card_pay") == WorldMap.card_pay_rect(0, n) and WorldMap.card_back_rect(0, n).encloses(WorldMap.card_pay_rect(0, n)), "world: after a flip card_pay is the back's pay lines")
	_cards_have_rects(t, map, &"world", [], "world")
	seen = _drain(tips)
	t.check(seen == [&"wm_card", &"wm_tier", &"wm_wishes"], "world: the first flip shows the wishes card (%s)" % [seen])
	map.close_fan()
	t.check(map.tip_rect(&"first_card") == Rect2(), "world: a folded fan has no card rect again")
	map.free()
	tips.free()
	Tips.reset()


static func _prepare(t) -> void:
	var god := GodSlot.make(1, "ruin", 7)
	god.learned = {"smite": 3, "ember": 1, "deathmark": 1}
	god.bought["slot"] = 1
	god.sealed = "smite"
	god.seal_nights = 2
	var tips := await _tips(t, god)
	var prep := PrepareScreen.new()
	prep.god = god
	t.root.add_child(prep)
	prep.setup(GodNight.def_for(god, "warning"), GodNight.night_loadout(god))
	t.check(prep.read_only and prep.mission.gauge(), "prepare: the test night is a gauge night")
	_cards_have_rects(t, prep, &"prepare", [], "prepare")
	t.check(prep.tip_rect(&"briefing") == PrepareScreen.PANEL and prep.tip_rect(&"might") == PrepareScreen.LOADOUT_BAR and prep.tip_rect(&"manifest") == PrepareScreen.MANIFEST_RECT
		and prep.tip_canvas() == prep._ui, "prepare: briefing, might and manifest are the screen's constants")
	var at: int = prep.shown().find("smite")
	t.check(at >= 0 and prep.tip_rect(&"sealed") == PrepareScreen.cell_rect(at, prep.shown().size()), "prepare: sealed is the barred power's card")
	var seen := _drain(tips)
	for id: StringName in [&"pr_brief", &"pr_might", &"pr_sealed", &"pr_go"]:
		t.check(seen.has(id), "prepare: %s shows (%s)" % [id, seen])
	prep.free()
	tips.free()
	Tips.reset()
	# The barred power on another tab: the tab that holds it.
	god.sealed = "deathmark"
	tips = await _tips(t, god)
	prep = PrepareScreen.new()
	prep.god = god
	t.root.add_child(prep)
	prep.setup(GodNight.def_for(god, "warning"), GodNight.night_loadout(god))
	var other: int = prep.tabs().find("death")
	t.check(prep.shown().find("deathmark") < 0 and other >= 0 and prep.tip_rect(&"sealed") == PrepareScreen.tab_rect(other, prep.tabs().size()), "prepare: a barred power on another tab points at that tab")
	prep.free()
	tips.free()
	Tips.reset()
	# No god (the board's test mode): no tutorial cards, no gauge.
	var plain := PrepareScreen.new()
	t.root.add_child(plain)
	plain.setup(TierBook.board("warning"), PackedStringArray())
	t.check(plain.tip_rect(&"might") == Rect2() and plain.tip_rect(&"sealed") == Rect2(), "prepare: no god, no might or sealed rect")
	plain.free()


## A won god night's results; `wishes` rows between the goal row and the Divine Power line.
static func _god_result(wishes: Array) -> Dictionary:
	return {"mission": "warning", "won": true, "reason": "warning", "time": 80.0,
		"goal": {"label": "Stop the three warnings", "done": true},
		"descend": {"tier": 1, "main": true, "main_reward": 10, "wishes": wishes, "earned": 30, "ascended": true},
		"god": {"divine_power": 120, "levels": PackedInt32Array([2, 3]), "points": 2, "lost": 0, "capped": false, "level": 3,
			"bar": [20, 50], "believers": 30, "faith": 30, "faith_total": 45, "notice": 0, "notice_change": 0, "night": 1,
			"bests": PackedStringArray()}}


static func _results(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var tips := await _tips(t, god)
	var two := [{"text": "Burn the moneylender's house", "reward": 10, "state": "granted", "lost": false, "type": "fire"},
		{"text": "Show me a sign", "reward": 5, "state": "failed", "lost": false, "type": "sign"}]
	var screen := ResultsScreen.new().setup(_god_result(two))
	t.root.add_child(screen)
	var gain: Rect2 = screen.tip_rect(&"gain")
	var wishes: Rect2 = screen.tip_rect(&"wish_rows")
	t.check(gain.has_area() and DESIGN.encloses(gain) and wishes.has_area() and DESIGN.encloses(wishes), "results: gain and wish_rows have area inside the design frame (%s, %s)" % [gain, wishes])
	# The Divine Power line is drawn under the board rows (_draw_descend), so the rows' rect is the one above on screen.
	t.check(wishes.end.y <= gain.position.y + 2.0 and wishes.size.y > ResultsScreen.DESCEND_ROW, "results: the two wish rows lie over the Divine Power line, not on it (%s, %s)" % [wishes, gain])
	t.check(screen.tip_canvas() == screen._ui and screen.tip_rect(&"nope") == Rect2(), "results: tip_canvas is the design frame, an unknown target is Rect2()")
	var seen := _drain(tips)
	t.check(seen == [&"rs_gain", &"rs_wishes"], "results: both cards show, gain first (%s)" % [seen])
	screen.free()
	var bare := ResultsScreen.new().setup(_god_result([]))
	t.root.add_child(bare)
	t.check(bare.tip_rect(&"gain").has_area() and bare.tip_rect(&"wish_rows") == Rect2(), "results: with no wishes wish_rows is Rect2() and gain still has area")
	bare.free()
	tips.free()
	Tips.reset()
	tips = await _tips(t, GodSlot.make(1, "ruin", 5))
	var again := ResultsScreen.new().setup(_god_result([]))
	t.root.add_child(again)
	t.check(_drain(tips) == [&"rs_gain"], "results: a night without wishes shows the gain card only")
	again.free()
	tips.free()
	Tips.reset()
	# A board night with no god (no Divine Power): no hooks, no cards.
	tips = await _tips(t, god)
	var board := ResultsScreen.new().setup({"mission": "warning", "won": true, "reason": "warning", "time": 80.0,
		"goal": {"label": "Stop the three warnings", "done": true}, "descend": {"tier": 1, "main": true, "main_reward": 10, "wishes": [], "earned": 10}})
	t.root.add_child(board)
	t.check(board.tip_rect(&"gain") == Rect2() and _drain(tips).is_empty(), "results: a board night (no god) gives no rects and no cards")
	board.free()
	tips.free()
	Tips.reset()


static func _tree(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var tips := await _tips(t, god)
	var screen := SkillTreeScreen.new()
	t.root.add_child(screen)
	screen.setup(god)
	_cards_have_rects(t, screen, &"tree", [], "tree")
	var node := screen.tip_rect(&"learned")
	t.check(screen.tip_rect(&"points") == screen.points_rect() and node.has_area() and screen.tip_canvas() == screen._ui, "tree: points is the points box, learned has area")
	var first := Vector2i(-1, -1)
	for tier in range(1, GodTree.TIERS + 1):
		for i in GodTree.PER_TIER:
			if first.x < 0 and screen.node_state(screen.centred, tier, i) == "learned":
				first = Vector2i(tier, i)
	t.check(first.x > 0 and node.get_center().is_equal_approx(TreeWheel.node_at(first.x, first.y)), "tree: learned is the first learned power's node on the wheel (%s)" % [first])
	# Another column with nothing learned in it: no learned rect.
	screen.centre((screen.centred + 1) % screen.columns().size())
	t.check(screen.tip_rect(&"learned") == Rect2() and screen.tip_rect(&"points").has_area(), "tree: a column with nothing learned has no learned rect")
	screen.centre(maxi(screen.columns().find(god.type), 0))
	var seen := _drain(tips)
	t.check(seen == [&"tr_points", &"tr_level"], "tree: both cards show, points first (%s)" % [seen])
	screen.free()
	t.check(Tips.current() == &"", "tree: freeing the screen leaves the runner quiet")
	tips.free()
	Tips.reset()


static func _faith(t) -> void:
	var god := GodSlot.make(1, "ruin", 5)
	var tips := await _tips(t, god)
	var screen := FaithScreen.new().setup(god)
	t.root.add_child(screen)
	_cards_have_rects(t, screen, &"faith", [], "faith")
	t.check(screen.tip_rect(&"first_row") == FaithScreen.row_rect(0) and screen.tip_canvas() == screen._ui and screen.tip_rect(&"nope") == Rect2(), "faith: first_row is the first row")
	var seen := _drain(tips)
	t.check(seen == [&"fa_buy"], "faith: the card shows (%s)" % [seen])
	screen.free()
	tips.free()
	Tips.reset()


## At a 960x540 area the overlay's rect is the design rect scaled by the frame and moved by the offset.
static func _mapping(t) -> void:
	UiScale.set_test_area(Vector2i(960, 540))
	var overlay := TipOverlay.new()
	t.root.add_child(overlay)
	await t.process_frame
	var god := GodSlot.make(1, "ruin", 5)
	var screens: Array = []
	var slots := SlotScreen.new()
	t.root.add_child(slots)
	slots.setup(BASE)
	screens.append([slots, &"new_slot"])
	var select := GodSelectScreen.new()
	t.root.add_child(select)
	select.setup()
	screens.append([select, &"ring"])
	var ch := GodChamber.new()
	t.root.add_child(ch)
	ch.setup(god, "", false, "")
	screens.append([ch, &"station:descend"])
	await t.process_frame
	var s := UiScale.frame_scale()
	var offset := UiScale.design_offset()
	t.check(is_equal_approx(s, 1.5) and offset == Vector2(0.0, 0.0), "mapping: a 960x540 area is a 1.5x frame at the origin (%s, %s)" % [s, offset])
	for pair: Array in screens:
		var host: Node = pair[0]
		var r: Rect2 = host.call("tip_rect", pair[1])
		var mapped := TipOverlay.to_overlay(r, host.call("tip_canvas"), overlay.surface())
		var want := Rect2(r.position * s + offset, r.size * s)
		t.check(mapped.position.is_equal_approx(want.position) and mapped.size.is_equal_approx(want.size), "mapping: %s %s lies at %s (want %s)" % [host.get_class(), pair[1], mapped, want])
	slots.free()
	select.free()
	ch.free()
	overlay.free()
	UiScale.set_test_area(Vector2i(640, 360))


static func _game(t) -> void:
	t.check(not Tips.allowed(PackedStringArray(["--tips-test"]), true), "game: Tips.allowed is false headless")
	var g := Game.new()
	g._make_tips(PackedStringArray(["--tips-test"]))  # headless here: no nodes
	t.check(g.get_child_count() == 0 and g.get_node_or_null("Tips") == null and g.get_node_or_null("TipOverlay") == null and Tips.live() == null,
		"game: built headless it has no Tips child and no TipOverlay child")
	g.free()
	var w := Game.new()
	w._make_tips(PackedStringArray(["--tips-test"]), false)  # as a window would
	var tips := w.get_node_or_null("Tips")
	var overlay := w.get_node_or_null("TipOverlay")
	t.check(tips is Tips and overlay is TipOverlay and tips.get_parent() == w and Tips.global_block.is_valid() and Tips.game_paused.is_valid(),
		"game: in a window both nodes are Game's children and Tips has its two hooks")
	t.check(not bool(Tips.global_block.call()) and not bool(Tips.game_paused.call()), "game: nothing blocks and nothing is paused at rest")
	w.free()
	Tips.reset()


## The god types of a card's own variants ("" for a card with none).
static func _types_of(c: Dictionary) -> Array:
	var types: Array = (c.types as Dictionary).keys()
	return types if not types.is_empty() else [""]


## Every card of `screen` with a target: the target resolves (by each god type the card has a variant for) to a rect with area inside the view.
static func _cards_resolve(t, s: Dictionary, screen: StringName, what: String, look: Callable) -> void:
	var m: Mission = s.m
	var view := Rect2(Vector2.ZERO, s.view)
	for c: Dictionary in TipBook.for_screen(screen):
		for type: String in _types_of(c):
			var rc := TipBook.resolved(c.id, type)
			if rc.target == &"":
				continue
			look.call(rc.target)
			var r := m.tip_rect(rc.target)
			t.check(r.has_area() and view.encloses(r), "%s: %s%s -> %s has a rect inside the view (%s)" % [what, c.id, ("/" + type) if type != "" else "", rc.target, r])


static func _mission(t) -> void:
	for view: Vector2 in [Vector2(640.0, 360.0), Vector2(1920.0, 1080.0)]:
		var s := Host.world(t, view, null, Host.god_loadout())
		var m: Mission = s.m
		var hud: Hud = s.hud
		var d: StarfallDirector = s.d
		var crowd: Crowd = s.crowd
		var rules: Rules = s.rules
		var tag := "mission %dx%d" % [view.x, view.y]
		Host.step(s, 3.0)
		var man: Person = d.watchman(0)
		var keeper: Person = crowd.bell.keeper
		Host.look(t, s, man.ground_pos)
		# The state each card's trigger needs, all at once.
		hud.push_banner("A WISH FAILED")
		crowd.suspicion.value = 0.5
		s.descent.tier = TraitBook.TIER  # (traits are a Tier 3 thing; the card is the HUD's plate wherever they come from)
		s.descent.set_traits([TraitBook.by_id("thunderstorm")] as Array[TraitDef])
		hud.play_began()
		rules.main_done = true
		d.gaze = GazeMeter.new()
		m._tip_cast = 0
		var first_key: String = rules.key(0)
		var look := func(target: StringName) -> void:
			Host.look(t, s, keeper.ground_pos if target == &"keeper" else man.ground_pos)
		# The brief's list at both sizes.
		var view_r := Rect2(Vector2.ZERO, view)
		for target: StringName in [&"objectives", &"task", &"clock", &"bar", StringName("tile:" + first_key), &"watchman"]:
			look.call(target)
			var r := m.tip_rect(target)
			t.check(r.has_area() and view_r.encloses(r), "%s: %s has area inside the view (%s)" % [tag, target, r])
		t.check(m.tip_rect(&"gaze").has_area() and d.gaze != null, "%s: with a Gaze kept the gaze bar has a rect" % tag)
		d.gaze = null
		t.check(m.tip_rect(&"gaze") == Rect2() and hud.gaze_rect() == Rect2(), "%s: gaze is Rect2() on The Warning (TUT-4: it keeps no Gaze)" % tag)
		d.gaze = GazeMeter.new()
		# Every card of the screen: the watchman at his post, the bar a strip; the bar open; the watchman running.
		_cards_resolve(t, s, &"mission", tag + " (post, strip)", look)
		hud.bar.open = true
		_cards_resolve(t, s, &"mission", tag + " (post, bar open)", look)
		t.check(m.tip_rect(&"first_tile") == hud.bar.tile_rect(0, view) and m.tip_rect(StringName("tile:" + first_key)) == hud.bar.tile_rect(hud.bar.digit_of(0), view), "%s: the open bar's tiles are the tiles" % tag)
		hud.bar.open = false
		t.check(m.tip_rect(&"first_tile") == hud.bar.rect(view) and m.tip_rect(&"bar") == hud.bar.rect(view), "%s: a shut bar's first tile is the strip" % tag)
		Host.step(s, 18.0)
		d.stars[0].set_off()
		Host.step(s, 0.3)
		t.check(not d.at_post(0) and d.running() != null, "%s: the first watchman has set off" % tag)
		man = d.running().messenger
		crowd.suspicion.value = 0.5  # (the crowd's steps let it fall)
		_cards_resolve(t, s, &"mission", tag + " (running)", look)
		# The cast tile follows the picked slot first, the last cast after it.
		(s.aim as Targeting).slot = 1
		t.check(m.tip_rect(&"cast_tile") == hud.bar.armed_rect(1, view), "%s: cast_tile is the picked slot's tile" % tag)
		(s.aim as Targeting).slot = -1
		t.check(m.tip_rect(&"cast_tile") == hud.bar.armed_rect(0, view), "%s: with nothing picked, the last cast's" % tag)
		m._tip_cast = -1
		t.check(m.tip_rect(&"cast_tile") == Rect2(), "%s: before any cast there is none" % tag)
		# m_arm on a night of no god type: first_tile, armed.
		m.god_night = false
		var arm := TipBook.resolved(&"m_arm", m.tip_god_type())
		t.check(arm.target == &"first_tile" and arm.until == &"armed" and m.tip_rect(arm.target).has_area(), "%s: m_arm of no god type points at the first tile and waits for any armed slot" % tag)
		(s.aim as Targeting).slot = 2
		t.check(m.tip_done(&"armed"), "%s: armed is any picked slot" % tag)
		(s.aim as Targeting).slot = -1
		m.god_night = true
		# Targets that are gone: the card re-centres (Rect2()).
		t.check(m.tip_rect(&"nope") == Rect2() and m.tip_rect(&"tile:nothing") == Rect2(), "%s: an unknown target is Rect2()" % tag)
		rules.main_done = false
		t.check(m.tip_rect(&"ascend") == Rect2(), "%s: the ascend plate is gone before the objective is done" % tag)
		Host.done(t, s)
	await t.process_frame


static func _cube(t) -> void:
	for view: Vector2 in [Vector2(640.0, 360.0), Vector2(1920.0, 1080.0)]:
		var core := CubeKit._world()
		core["free"] = func() -> void: CubeKit._done(core)
		var s := Host.attach(t, core, view)
		var m: Mission = s.m
		var d: CubeDirector = s.d
		var tag := "cube %dx%d" % [view.x, view.y]
		var look := func(target: StringName) -> void:
			Host.look(t, s, d.maze.slots()[0].at if target == &"gate_spot" else d.maze.tree_at())
		_cards_resolve(t, s, &"cube", tag, look)
		# gate_spot is the first gate still free; with gate 0 raised it is gate 1's.
		var first := m.tip_rect(&"gate_spot")
		m.tip_shown(&"cu_gate")
		t.check(not m.tip_done(&"gate_set"), "%s: gate_set is false before a stone is placed" % tag)
		t.check(d.toggle_gate(0) == "" and m.tip_done(&"gate_set"), "%s: gate_set is true once a stone is raised" % tag)
		Host.look(t, s, d.maze.slots()[1].at)
		t.check(m.tip_rect(&"gate_spot").has_area() and m.tip_rect(&"gate_spot") != first, "%s: gate_spot moves on to the next free gate" % tag)
		t.check(m.tip_rect(&"maze").has_area() and Rect2(Vector2.ZERO, view).encloses(m.tip_rect(&"maze")), "%s: the maze is on screen" % tag)
		Host.done(t, s)
	City.use(&"aldermere")
	await t.process_frame
