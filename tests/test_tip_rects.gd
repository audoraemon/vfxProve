extends RefCounted
## The tutorial's screen hooks A (Task 4): the slot select, god select, Chamber, World Map and Prepare answer the host contract. For every TipBook card
## of these screens, in the state its trigger needs, tip_rect(target) has area and lies inside the design frame; the events the screens raise
## really show their cards (a real Tips node, no overlay); the rect maps to the overlay by the frame's scale and offset; and a Game built
## headless has no Tips and no TipOverlay (F16).

const SETTINGS := "user://test_tip_rects_settings.cfg"
const BASE := "user://test_tip_rects_god_"
const DESIGN := Rect2(Vector2.ZERO, Vector2(640.0, 360.0))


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
	var seen := _drain(tips)
	t.check(seen.is_empty(), "world: nothing shows before the fan opens (%s)" % [seen])
	map.open_fan()
	n = map.cards.size()
	t.check(n == 2 and map.tip_canvas() == map._ui, "world: a tier 2 god deals two cards")
	t.check(map.tip_rect(&"first_card") == WorldMap.card_rect(0, n) and map.tip_rect(&"card_pay") == WorldMap.card_pay_rect(0, n), "world: first_card and card_pay are card 0's")
	_cards_have_rects(t, map, &"world", [], "world")
	var tier2 := -1
	for i in n:
		if tier2 < 0 and map.cards[i].tier >= 2:
			tier2 = i
	t.check(tier2 >= 0 and map.tip_rect(&"tier_mark") == map.card_badge_rect(tier2, n), "world: tier_mark is the first Tier 2 card's badge (card %d)" % tier2)
	t.check(WorldMap.card_rect(0, n).encloses(WorldMap.card_pay_rect(0, n)) and WorldMap.card_rect(tier2, n).encloses(map.card_badge_rect(tier2, n)), "world: the pay and badge rects lie on their card")
	seen = _drain(tips)
	t.check(seen == [&"wm_card", &"wm_wishes", &"wm_tier"], "world: fan_open shows the card, then its pay line, and first_tier2_card the badge (%s)" % [seen])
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
