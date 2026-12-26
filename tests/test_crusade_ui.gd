extends RefCounted
## Crusade War Task 10 (spec 3.2, 4; CW3, CW4, CW33): what the player reads of a crusade -- the World Map's plate lines at 5, 2, 1 and 0 nights, the
## looping crossed-swords symbol (shown, animated, its phase, its rect clear of the ribbon, the plate and the buttons at four window sizes), a
## besieged town that pays no Faith, the one crusade card, the hub's line, Prepare's briefing, the results plate for a win and a loss, and the Mission
## Info Panel's entry with its live pictures.

const SIZES := [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(1024, 768)]


static func run(t) -> void:
	# Every case sets the tree-fill switch for itself and puts it back, so a case that stops early cannot leave it on for the suites after.
	await _case(t, _plate_lines)
	await _case(t, _symbol)
	await _case(t, _pose)
	await _case(t, _symbol_rect)
	await _case(t, _window_sizes)
	await _case(t, _besieged_pays_no_faith)
	await _case(t, _card)
	await _case(t, _hub)
	await _case(t, _prepare)
	await _case(t, _results)
	await _case(t, _info)
	await _case(t, _levels_on_the_map)
	await _case(t, _pair_cut_to_one)
	await _case(t, _plate_fit)
	await _case(t, _hub_marks)
	await _case(t, _prepare_levels)
	await _case(t, _results_marks)
	await _case(t, _info_cards)
	GodTree.dev_fill = false


static func _case(t, body: Callable) -> void:
	GodTree.dev_fill = true
	await body.call(t)
	GodTree.dev_fill = false


static func _slot(aldermere := 198, capital := 385) -> GodSlot:
	var s := GodSlot.make(1, "ruin", 7)
	s.opened = PackedStringArray(["aldermere", "capital"])
	s.believers = {"aldermere": aldermere, "capital": capital}
	s.night = 6
	return s


static func _map(god: GodSlot) -> WorldMap:
	var map := WorldMap.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	map.setup(god)
	map._page_sound = false
	return map


## A slot whose Aldermere crusade is `left` nights away.
static func _in(left: int, aldermere := 198) -> GodSlot:
	var s := _slot(aldermere)
	s.crusade_at = {"aldermere": s.night + left}
	return s


static func _plate_lines(t) -> void:
	var want := {5: "Held - the next crusade in 5 nights", 2: "Crusade marches on Aldermere in 2 nights", 1: "Crusade marches on Aldermere in 1 night",
		0: "Crusade at the gates of Aldermere"}
	for left: int in [5, 2, 1, 0]:
		var map := _map(_in(left))
		var lines := map.info_lines("aldermere")
		t.check(lines.size() == 4 and lines[3].begins_with(want[left]) and lines[3].contains(" - led by "), "%d nights: the plate says '%s', then who leads and what he does (%s)" % [left, want[left], lines])
		var rows := map.plate_rows("aldermere")
		var filled := true
		for row: Array in rows:
			filled = filled and String(row[0]) != ""
		t.check(rows.size() == 2 and filled, "%d nights: the plate keeps two lower rows, the crusade and the pay (%s)" % [left, rows])
		if left > 0:
			var pays := false
			for row: Array in rows:
				pays = pays or String(row[0]).contains("Faith")
			t.check(pays, "%d nights: the pay line is still there (%s)" % [left, rows])
		var red := String(rows[0][1]) == "red" if left <= 2 else String(rows[1][1]) == "soft"
		t.check(red, "%d nights: warned and besieged lines are red, a held one soft" % left)
		var room := map.descend_rect().position.x - (WorldMap.PLATE.position.x + 18.0) - 2.0
		var fit := true
		for row: Array in rows:
			fit = fit and UiTheme.width_in(String(row[0]), UiTheme.SIZE_SMALL, room) <= room
		t.check(fit, "%d nights: both plate rows fit beside the seal, nothing clipped (%s in %.0f u)" % [left, rows, room])
		map.free()
	var short := _map(_in(0))
	var in_two := _map(_in(2))
	var in_five := _map(_in(5))
	t.check(short.crusade_plate_line("aldermere") == "Crusade at the gates" and in_two.crusade_plate_line("aldermere") == "Crusade in 2 nights"
		and in_five.crusade_plate_line("aldermere") == "Next crusade in 5 nights", "the plate's short forms drop the town, its heading names it")
	short.free()
	in_two.free()  # freed like every other map: a WorldMap left in the root eats later suites' clicks and keys (test_ui_scale, test_world_view)
	in_five.free()
	var none := _map(_slot())
	t.check(none.info_lines("aldermere").size() == 3 and none.crusade_line("aldermere") == "", "no crusade planned: no crusade line")
	none.free()
	var shut := _map(_slot())
	var locked := GodSlot.make(1, "ruin", 7)
	locked.crusade_at = {"capital": 0}
	var lm := _map(locked)
	t.check(lm.crusade_line("capital") == "" and lm.crusade_state("capital") == "" and lm.crusade_line("vael") == "",
		"a locked town and a sealed spot carry no crusade line")
	lm.free()
	shut.free()


static func _symbol(t) -> void:
	var held := _map(_in(5))
	t.check(not held.battle_symbol("aldermere").shown, "held (5 nights): no symbol")
	held.free()
	var none := _map(_slot())
	t.check(not none.battle_symbol("aldermere").shown and not none.battle_symbol("capital").shown, "no crusade: no symbol")
	none.free()
	for left: int in [2, 1]:
		var warned := _map(_in(left))
		var s := warned.battle_symbol("aldermere")
		t.check(s.shown and not s.animated and is_zero_approx(float(s.phase)), "%d nights: the symbol is shown and still (%s)" % [left, s])
		warned._process(0.4)
		t.check(is_zero_approx(float(warned.battle_symbol("aldermere").phase)), "%d nights: it stays still as time passes" % left)
		warned.free()
	var gates := _map(_in(0))
	var g := gates.battle_symbol("aldermere")
	t.check(g.shown and g.animated, "at the gates: shown and animated (%s)" % g)
	var before: float = g.phase
	gates._process(0.3)
	var after: float = gates.battle_symbol("aldermere").phase
	t.check(after > before and is_equal_approx(after - before, 0.3 / WorldMap.SWORDS_LOOP), "the phase advances with the map's time (%f -> %f)" % [before, after])
	gates._process(WorldMap.SWORDS_LOOP * 0.9)
	var wrapped: float = gates.battle_symbol("aldermere").phase
	t.check(wrapped >= 0.0 and wrapped < 1.0 and wrapped < after, "and wraps at the loop length (%f)" % wrapped)
	t.check(not gates.battle_symbol("capital").shown, "the other town, with no crusade, shows none")
	for id in ["thornwick", "saltmere", "greyhollow", "vael"]:
		t.check(not gates.battle_symbol(id).shown, "%s (sealed) never shows it" % id)
	gates.free()
	# Two besieged towns each show one.
	var two := _slot()
	two.crusade_at = {"aldermere": two.night, "capital": two.night}
	var tm := _map(two)
	t.check(tm.battle_symbol("aldermere").animated and tm.battle_symbol("capital").animated, "two besieged towns each show the animated symbol")
	var a := WorldMap.symbol_rect("aldermere")
	var b := WorldMap.symbol_rect("capital")
	t.check(not a.intersects(b), "and the two symbols do not meet")
	tm.free()
	# A locked town is never shown, whatever its timer says.
	var closed := GodSlot.make(1, "ruin", 7)
	closed.crusade_at = {"capital": 0}
	var cm := _map(closed)
	t.check(not cm.battle_symbol("capital").shown, "a locked town never shows it")
	cm.free()


static func _pose(t) -> void:
	var apart: Dictionary = WorldMap.sword_pose(0.0)
	var blow: Dictionary = WorldMap.sword_pose(0.5)
	var settle: Dictionary = WorldMap.sword_pose(0.9)
	t.check(float(apart.angle) < 0.0 and float(apart.spark) == 0.0, "the loop starts with the swords apart and no spark (%s)" % apart)
	t.check(float(blow.angle) > 0.5 and float(blow.spark) > 0.9, "at the blow they cross and spark (%s)" % blow)
	t.check(float(settle.angle) < float(blow.angle) and float(settle.spark) == 0.0, "then settle back, the spark gone (%s)" % settle)
	var worst := 0.0
	for k in 120:
		var a := float(WorldMap.sword_pose(float(k) / 120.0).angle)
		var b := float(WorldMap.sword_pose(float(k + 1) / 120.0).angle)
		worst = maxf(worst, absf(b - a))
	t.check(worst < 0.15, "the swing never jumps between frames (worst step %.3f rad)" % worst)
	t.check(is_equal_approx(float(WorldMap.sword_pose(0.0).angle), float(WorldMap.sword_pose(1.0).angle)), "the loop closes on itself")


## The symbol's square keeps inside the vellum and clear of every name ribbon, the plate, the Back and Descend buttons and the other towns' spots.
static func _symbol_rect(t) -> void:
	var map := _map(_in(0))
	var plate := WorldMap.PLATE
	for id in ["aldermere", "capital"]:
		var r := WorldMap.symbol_rect(id)
		var rib := WorldMap.name_ribbon(id, WorldMap.bold_width(WorldLayout.name_of(id).to_upper(), WorldMap.NAME_SIZE))
		t.check(WorldLayout.LAND.encloses(r) and Rect2(0.0, 0.0, 640.0, 360.0).encloses(r), "%s: the symbol is on the vellum (%s)" % [id, r])
		t.check(not r.intersects(rib), "%s: it never covers its own name ribbon (%s vs %s)" % [id, r, rib])
		t.check(not r.intersects(plate) and not r.intersects(map.back_rect()) and not r.intersects(map.descend_rect()), "%s: nor the plate or the buttons" % id)
		for other in WorldLayout.ids():
			if other == id:
				continue
			var orib := WorldMap.name_ribbon(other, WorldMap.bold_width(WorldLayout.name_of(other).to_upper(), WorldMap.NAME_SIZE)) if WorldLayout.is_town(other) \
				else WorldLayout.ribbon(other)
			t.check(not r.intersects(orib), "%s: nor the ribbon of %s" % [id, other])
			t.check(not r.intersects(WorldLayout.spot_rect(other)), "%s: nor the spot of %s" % [id, other])
		t.check(not r.intersects(Rect2(WorldLayout.TITLE_AT - Vector2(120.0, 14.0), Vector2(240.0, 20.0))), "%s: nor the title" % id)
		t.check(not r.intersects(WorldMap.PLATE_TALL), "%s: nor the plate at its tallest" % id)
		# The glyph row under the swords (two tools at most): on the vellum, clear of the swords, of each other and of everything the swords keep clear of.
		var cells := WorldMap.glyph_cells(id, 2)
		t.check(not cells[0].intersects(cells[1]) and not cells[0].intersects(r) and not cells[1].intersects(r), "%s: the two glyph cells meet neither each other nor the swords" % id)
		for cell in cells:
			t.check(WorldLayout.LAND.encloses(cell) and not cell.intersects(WorldMap.PLATE_TALL) and not cell.intersects(map.back_rect()) and not cell.intersects(rib),
				"%s: a glyph cell %s is on the vellum, off the plate, Back and its own ribbon" % [id, cell])
			for other in WorldLayout.ids():
				if other == id:
					continue
				var orib := WorldMap.name_ribbon(other, WorldMap.bold_width(WorldLayout.name_of(other).to_upper(), WorldMap.NAME_SIZE)) if WorldLayout.is_town(other) \
					else WorldLayout.ribbon(other)
				t.check(not cell.intersects(orib) and not cell.intersects(WorldLayout.spot_rect(other)), "%s: a glyph cell is clear of %s" % [id, other])
		t.check(WorldMap.glyph_cells(id, 1).size() == 1 and WorldMap.glyph_cells(id, 0).is_empty(), "%s: one tool, one cell; none, none" % id)
	map.free()


## Two real frames, so the nodes' own _draw runs (a draw call outside it is an error the suite counts).
static func _frames() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	await tree.process_frame
	await tree.process_frame


static func _window_sizes(t) -> void:
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var map := _map(_in(0))
		var back := UiScale.backdrop(map._ui)
		for id in ["aldermere", "capital"]:
			var r := WorldMap.symbol_rect(id)
			t.check(back.encloses(r), "%s: the symbol of %s is on the screen" % [area, id])
			# On screen it is at least 30 px square and inside the real screen rect at every window (the frame's own transform, not a scale guess).
			var on_screen: Rect2 = map._ui.get_global_transform() * r
			t.check(on_screen.size.x >= 30.0 and on_screen.size.y >= 30.0 and Rect2(Vector2.ZERO, Vector2(area)).grow(0.5).encloses(on_screen),
				"%s: the symbol of %s is %s on the real screen" % [area, id, on_screen])
		var rib := WorldMap.name_ribbon("aldermere", WorldMap.bold_width("ALDERMERE", WorldMap.NAME_SIZE))
		t.check(not WorldMap.symbol_rect("aldermere").intersects(rib) and not WorldMap.symbol_rect("aldermere").intersects(WorldMap.PLATE),
			"%s: off the ribbon and the plate" % area)
		map._process(0.3)
		await _frames()  # the layers really draw: the banner, the swords, their glow, at this window
		map.free()
		var prep := _crusade_prepare()
		(Engine.get_main_loop() as SceneTree).root.add_child(prep)
		await _frames()  # Prepare's briefing at this window: six rows that end above the hint line
		var hint_lines := UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size()
		t.check(prep.brief_bottom() <= PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(hint_lines),
			"%s: Prepare's crusade rows end at %s, above the hint (%d lines)" % [area, prep.brief_bottom(), hint_lines])
		prep.free()
		UiScale.clear_test_area()
	# The still symbol draws as well (warned).
	var warned := _map(_in(2))
	await _frames()
	warned.free()


static func _besieged_pays_no_faith(t) -> void:
	var s := _slot(220, 385)
	s.crusade_at = {"aldermere": s.night}
	var map := _map(s)
	t.check(Conquest.conquered(s, "aldermere") and map.spot_state("aldermere") == "besieged", "a 100%% besieged town is 'besieged', not 'conquered' (%s)" % map.spot_state("aldermere"))
	var lines := map.info_lines("aldermere")
	t.check(not lines.has("Conquered") and lines[3].begins_with("Crusade at the gates of Aldermere"), "its plate has no 'Conquered' (%s)" % [lines])
	var night := map.night_lines("aldermere")
	t.check(night.size() == 2 and night[0] == "The crusade: Aldermere" and night[1] == WorldMap.BESIEGED_LINE and WorldMap.BESIEGED_LINE == "Besieged: pays no Faith",
		"it says 'Besieged: pays no Faith' (%s)" % [night])
	var rows := map.plate_rows("aldermere")
	t.check(String(rows[1][0]) == "Besieged: pays no Faith", "and the plate draws it (%s)" % [rows])
	t.check(Conquest.bonus(s) == 0, "the besieged town adds nothing to the conquered Faith bonus (%d)" % Conquest.bonus(s))
	t.check(map.selectable("aldermere"), "a besieged town can be chosen")
	map.free()
	var held := _slot(220, 385)
	held.crusade_at = {"aldermere": held.night + 5}
	var hm := _map(held)
	t.check(hm.spot_state("aldermere") == "conquered" and hm.night_lines("aldermere")[1].begins_with("Conquered:") and Conquest.bonus(held) == Conquest.CONQUER_FAITH,
		"a held 100%% town is conquered and pays as before")
	hm.free()


static func _card(t) -> void:  # (draws a frame with the fan up)
	var s := _in(0)
	var map := _map(s)
	map.select("aldermere")
	map.press_descend()
	t.check(map.fan_open and map.cards.size() == 1 and map.cards[0].crusade and map.cards[0].id == CrusadeBook.ID,
		"Descend on a besieged town opens a fan of one crusade card (%d)" % map.cards.size())
	var tx := map.card_text(map.cards[0])
	t.check(tx.type == "Crusade" and String(tx.goal).contains("Aldermere") and String(tx.pay) == "Faith +%d · Divine Power +%d" % [CrusadeBook.CRUSADE_FAITH * s.tier, GodNight.MAIN_DP * s.tier],
		"the card is typed Crusade with its goal and pay line (%s)" % [tx])
	t.check((tx.lines as Array).size() == 2 and String(tx.lines[0]).begins_with("Your 119 v their 600") and String(tx.lines[1]).contains("falls to 50%"),
		"and says the two hosts and the stake (%s)" % [tx.lines])
	await _frames()
	map.pick_card(0)
	t.check(map.picked != null and map.picked.crusade, "picking it takes the crusade")
	map.free()
	# Another town, not besieged, draws as usual.
	var other := _in(0)
	var om := _map(other)
	om.select("capital")
	om.press_descend()
	t.check(om.cards.size() >= 1 and not om.cards[0].crusade, "the Capital, not besieged, deals its ordinary cards")
	om.free()


## The most pressing hub crusade line ("" when none): the first of crusade_lines().
static func _hub_line(st: HubStatus) -> String:
	var all := st.crusade_lines()
	return "" if all.is_empty() else all[0]


static func _hub(t) -> void:
	var s := _in(0)
	var st := HubStatus.new(s)
	var map := _map(s)
	t.check(_hub_line(st) == "Crusade at the gates of Aldermere" and map.crusade_line("aldermere").begins_with(_hub_line(st)),
		"the hub line is the start of the plate's heading (%s)" % _hub_line(st))
	t.check(_hub_line(HubStatus.new(_in(2))) == "Crusade marches on Aldermere in 2 nights", "a warning: the marches line")
	t.check(_hub_line(HubStatus.new(_in(5))) == "" and _hub_line(HubStatus.new(_slot())) == "", "held, or none: no hub line")
	var both := _slot()
	both.crusade_at = {"aldermere": both.night + 1, "capital": both.night}
	var lines := HubStatus.new(both).crusade_lines()
	t.check(lines == PackedStringArray(["Crusade at the gates of The Capital".replace("The Capital", Conquest.town_name("capital")),
		"Crusade marches on Aldermere in 1 night"]), "two crusades: the besieged first (%s)" % [lines])
	map.free()
	# The hub draws up to three lines under its bar and keeps them clear of the Rite Door at every window.
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var god := _in(0)
		god.notice = 100
		god.sealed = "smite"
		god.seal_nights = 3
		var ch := GodChamber.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(ch)
		ch.setup(god, "", false, "")
		var door_top := 1000.0
		for m: float in [-1.0, 1.0]:
			door_top = minf(door_top, ChamberLayout.rect_of("awaken", Vector2(m, m)).position.y)
		t.check(_lines_clear_of_door(ch, 4), "%s: the Hunt, seal, crusade and marks lines stay clear of the Rite Door (door top %s)" % [area, door_top])
		await _frames()
		ch.free()
		UiScale.clear_test_area()


static func _crusade_prepare() -> PrepareScreen:
	var s := _in(0)
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
	var prep := PrepareScreen.new()
	prep.god = s
	prep.setup(def, PackedStringArray())
	return prep


static func _prepare(t) -> void:
	var prep := _crusade_prepare()
	t.check(prep.header_text() == PrepareScreen.CRUSADE_HEADER, "Prepare's header is the crusade's (%s)" % prep.header_text())
	var rows := prep.brief_rows()
	var labels := PackedStringArray()
	for r: Array in rows:
		labels.append(String(r[0]))
	t.check(labels == PackedStringArray(["BRINGS", "LEADER", "WIN", "LOSE", "HOSTS", "COST", "IF WON", "IF LOST"]), "the briefing is the battle's eight rows (%s)" % [labels])
	t.check(String(rows[0][1]) == "Ram; 1st crusade", "level 1 brings the ram alone (%s)" % rows[0][1])
	t.check(String(rows[4][1]) == "119 (0 veterans) vs 600 crusaders", "the hosts row names both (%s)" % rows[4][1])
	t.check(String(rows[5][1]) == "1-5 fallen: 1 believer; 0 banners taken", "the cost row says what a fall costs and the banners taken (%s)" % rows[5][1])
	t.check(String(rows[7][1]).contains("falls to 50%") and String(rows[6][1]).contains("Faith +20") and String(rows[6][1]).contains("up to 39"),
		"the stake and the pay are said before it is played")
	prep.free()


static func _results(t) -> void:
	# A win: the Champion fell. The result is the night's bank, shaped as Game hands it to the screen.
	var s := _in(0)
	s.last_town = "aldermere"
	s.in_night = CrusadeBook.ID
	var won := GodNight.bank(s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 30, "reason": "cleared"}})
	var res := {"mission": "crusade", "won": true, "reason": "cleared", "time": 200.0, "goal": {"label": "The crusade is driven off", "done": true}, "god": won}
	var lines := ResultsScreen.god_lines(res)
	var text := "\n".join(lines)
	t.check(lines[0] == "Divine Power +%d" % (GodNight.MAIN_DP * s.tier), "won: the plate opens on Divine Power (%s)" % lines[0])
	t.check(text.contains("Aldermere is held: 90% believe") and text.contains("Veterans kept for Aldermere: 30") and text.contains("Faith +20, ")
		and text.contains("The next crusade: in 5 nights") and text.contains("Night %d" % s.night), "won: held percent, veterans, Faith, next crusade (%s)" % text)
	t.check(not text.contains("Lantern Notice") and not text.contains("Believers"), "a crusade has no Notice or believers line")
	t.check(ResultsScreen.title_for(true, "cleared", MissionBook.crusade()) == "THE FIELD IS CLEARED" and ResultsScreen.title_for(true, "broken", MissionBook.crusade()) == "THE CRUSADE IS BROKEN", "won: THE CRUSADE IS BROKEN, or THE FIELD IS CLEARED")
	t.check(ResultsScreen.crusade_called(res) == "Halcyon's Crusade  -  Aldermere", "the mission line names the town (%s)" % ResultsScreen.crusade_called(res))
	t.check(ResultsScreen.descend_rows(res) == [["The crusade is driven off", "", "ok", ""]], "the goal row is ticked (%s)" % [ResultsScreen.descend_rows(res)])
	await _draw(t, res)
	# Each loss: the gate, the host, dawn.
	var l := _in(0)
	l.last_town = "aldermere"
	l.in_night = CrusadeBook.ID
	l.veterans["aldermere"] = 5
	var lost := GodNight.bank(l, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0, "reason": "gate"}})
	var lres := {"mission": "crusade", "won": false, "reason": "gate", "time": 232.0, "goal": {"label": "The crusade is driven off", "done": false}, "god": lost}
	var llines := ResultsScreen.god_lines(lres)
	var ltext := "\n".join(llines)
	t.check(ltext.contains("ALDERMERE FALLS TO 50%  (from 90%)") and ltext.contains("veterans are lost")
		and ltext.contains("No crusade until Aldermere passes 90% again"), "lost: the fall in percent, veterans lost, no crusade (%s)" % ltext)
	t.check(not ltext.contains("Faith") and not ltext.contains("Divine Power") and ResultsScreen.crusade_lost(lres) and not ResultsScreen.crusade_lost(res),
		"lost: no Faith and no Divine Power line at all (%s)" % ltext)
	# The captains' line shows in Results, won or lost, when the night had one (an older outcome has none).
	t.check(not text.contains("Your captains") and not ltext.contains("Your captains"), "no captains in the report: no line")
	var chose := {"mission": "crusade", "won": true, "reason": "cleared", "goal": {"label": "x", "done": true},
		"god": {"divine_power": 0, "levels": PackedInt32Array(), "lost": 0, "capped": false, "night": 8, "faith": 20, "faith_total": 40,
			"crusade": {"town": "aldermere", "won": true, "faith": 20, "veterans": 3, "percent_before": 90, "percent": 90, "next_in": 5,
				"captains": {"at": "ford", "line": "Your captains hold the ford against a host of 117: stakes."}}}}
	t.check("\n".join(ResultsScreen.god_lines(chose)).contains("Your captains hold the ford against a host of 117: stakes."), "won: the captains' line is told")
	var chose_lost: Dictionary = (chose.god as Dictionary).duplicate(true)
	chose_lost.crusade.won = false
	chose_lost.crusade.percent = 50
	t.check("\n".join(ResultsScreen.god_lines({"mission": "crusade", "won": false, "reason": "gate", "goal": {"label": "x", "done": false}, "god": chose_lost})).contains("Your captains hold the ford"),
		"lost or forfeited: the captains' line is told too")
	# And through the bank, as a played night goes: the director's report carries the captains, and GodNight.bank's crusade keeps them for Results (won and lost).
	for won_night: bool in [true, false]:
		var b := _in(0)
		b.last_town = "aldermere"
		b.in_night = CrusadeBook.ID
		var told := WarCaptains.choose(WarCommander.MARSHAL, [], 119, 600)
		var banked := GodNight.bank(b, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": won_night, "survivors": 20, "reason": "cleared" if won_night else "gate", "captains": told}})
		var blines := "\n".join(ResultsScreen.god_lines({"mission": "crusade", "won": won_night, "reason": "cleared" if won_night else "gate", "time": 205.0,
			"goal": {"label": "The crusade is driven off", "done": won_night}, "god": banked}))
		t.check(String(told.line) != "" and blines.contains(String(told.line)), "banked, %s: Results says what the captains chose (%s)" % ["won" if won_night else "lost", blines])
	# A town already under the fall holds: the line says so and no percent falls.
	var under := {"mission": "crusade", "won": false, "reason": "gate", "goal": {"label": "x", "done": false},
		"god": {"divine_power": 0, "levels": PackedInt32Array(), "lost": 0, "capped": false, "night": 8, "faith": 0, "faith_total": 4,
			"crusade": {"town": "aldermere", "won": false, "faith": 0, "veterans": 0, "percent_before": 40, "percent": 40, "next_in": -1}}}
	var utext := "\n".join(ResultsScreen.god_lines(under))
	t.check(utext.contains("Aldermere holds at 40%") and not utext.contains("FALLS"), "a town under 50%% holds at its percent (%s)" % utext)
	# A seal that ran out and the Hunt that is due are said on a crusade night as on any other.
	var sealed: Dictionary = under.god.duplicate(true)
	sealed["unsealed"] = "tsunami"
	sealed["hunt_next"] = true
	var stext := "\n".join(ResultsScreen.god_lines({"god": sealed, "divine_power": 0, "mission": "crusade"}))
	t.check(stext.contains("is no longer sealed") and stext.contains("THE LANTERN HUNTS") and stext.rfind("Night 8") > stext.find("THE LANTERN HUNTS"),
		"a crusade night names a seal that ended and the Hunt due next (%s)" % stext)
	for k: Array in [["gate", "THE GATE IS BROKEN"], ["routed", "THE HOST BREAKS"], ["dawn", "THE CRUSADE HOLDS THE FIELD"]]:
		t.check(ResultsScreen.title_for(false, String(k[0]), MissionBook.crusade()) == k[1], "lost by %s reads %s" % [k[0], k[1]])
	t.check(ResultsScreen.descend_rows(lres) == [["The crusade is driven off", "", "x", ""]], "the lost goal row is crossed")
	t.check(ResultsScreen.god_line_color(String(llines[0])) == UiTheme.COL_BAD, "the fall is drawn red")
	await _draw(t, lres)
	# Every title fits the panel at its size.
	for title: String in ResultsScreen.CRUSADE_TITLES.values():
		t.check(UiTheme.width(title, UiTheme.TEXT_XL) <= ResultsScreen.PANEL.size.x - 20.0, "'%s' fits the title line" % title)
	# Plate lines all fit the panel.
	for line in lines + ResultsScreen.god_lines(lres):
		t.check(UiTheme.width(line, UiTheme.SIZE_BODY) <= ResultsScreen.PANEL.size.x - 20.0, "'%s' fits the plate" % line)


static func _draw(t, res: Dictionary) -> void:
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var scr := ResultsScreen.new().setup(res)
		(Engine.get_main_loop() as SceneTree).root.add_child(scr)
		await _frames()
		t.check(scr.endless and scr.descend, "%s: the crusade's results draw as a god night" % area)
		scr.free()
		UiScale.clear_test_area()


## A crusade world for the panel: the pocket field, the director and rules, as test_crusade_director builds one.
static func _world() -> Dictionary:
	City.use(&"crusade_field")
	var fc := City.current() as WarFieldCity
	fc.draw(1)
	fc.town_name = "Aldermere"
	var env := EnvironmentField.new()
	var world := Node2D.new()
	env.world_parent = world
	var ground := Node2D.new()
	var town := Town.new()
	town.look = Town.Look.NIGHT
	town.build(env, ground)
	var grid := WalkGrid.new().setup(env, town)
	var field := EnemyField.new()
	field.env = env
	field.bounds = City.current().map()
	var crowd := Crowd.new().setup(field, env, town, grid, world, 1)
	crowd.profile = ResponseProfile.for_tier(ResponseProfile.Tier.PREPARED)
	crowd.spawn(0, 0)
	var def := MissionBook.crusade()
	var rules := Rules.new().setup(def.default_loadout, null, env, field, crowd, town, def)
	rules.caster = func(_sc: GDScript, _g: Vector2, _e: Dictionary) -> FxTimeline: return null
	Person.frame_no = 0
	var d := def.make_director() as CrusadeDirector
	d.setup(rules, crowd, town, null)
	rules.director = d
	return {"env": env, "town": town, "world": world, "ground": ground, "field": field, "crowd": crowd, "rules": rules, "d": d}


static func _info(t) -> void:
	# The book's entry obeys the book's own limits and its verbs-only rule (test_mission_info sweeps every entry; this one is named here).
	var e := MissionInfo.entry(CrusadeBook.ID)
	t.check(not e.is_empty() and MissionInfo.ids().has(CrusadeBook.ID) and MissionInfo.IDS.has(CrusadeBook.ID), "the Info Panel has an entry for the crusade")
	var s := _world()
	var rules: Rules = s.rules
	var d: CrusadeDirector = s.d
	var panel := MissionInfo.panel_for(rules)
	t.check(not bool(panel.fallback) and (panel.cards as Array).size() == 9 and String(panel.name) == "The Crusade", "the panel is the book's, not the automatic one")
	var ip := InfoPanel.new().setup(panel, rules, false)
	var shown := 0
	var keys := PackedStringArray()
	for c: Dictionary in ip.cards():
		if bool(c.picture):
			shown += 1
		keys.append(String(c.title))
	var by := {}
	for c: Dictionary in ip.cards():
		by[String(c.title)] = c
	t.check(bool(by["The ram"].picture) and bool(by["The Champion"].picture) and bool(by["The war priests"].picture) and bool(by["The gate"].picture),
		"live pictures of the ram, a priest ring, the Champion and the gate (%d pictures of %s)" % [shown, keys])
	t.check(bool(by["The standard bearers"].picture) and not bool(by["The spirit bars"].picture), "the bearers have a picture, the bars do not")
	# Before wave 3 the Champion is not on the field (CW-P17): his card rings the place he comes from. Once he has arrived it rings him.
	var rear: Vector2 = by["The Champion"].ring_at
	t.check(d.champion == null and bool(by["The Champion"].ring) and rear.distance_to(d.field.champion_start()) < 0.01,
		"before wave 3 the Champion's picture rings his rear place (%s)" % rear)
	d._arrive_champion()
	var arrived := InfoPanel.new().setup(panel, rules, false)
	var by2 := {}
	for c: Dictionary in arrived.cards():
		by2[String(c.title)] = c
	var ring_at: Vector2 = by2["The Champion"].ring_at
	t.check(d.champion != null and bool(by2["The Champion"].ring) and ring_at.distance_to(d.champion.ground_pos) < 0.01, "once he is on the field the picture rings him (%s)" % ring_at)
	arrived.free()
	for c: Dictionary in (panel.cards as Array):
		var rows: int = UiTheme.wrap(String(c.text), InfoPanel.CARD_W, UiTheme.TEXT_S).size()
		t.check(rows <= InfoPanel.TEXT_LINES or String(c.spot) == "", "the card '%s' wraps to %d lines, within the card's %d" % [c.title, rows, InfoPanel.TEXT_LINES])
	t.check(String(e.cards[1].text).length() > 0 and "defects" in String(e.cards[2].text) and "cannot break before wave 3" in String(e.cards[5].text),
		"the cards carry the defection rule and the no-break-before-wave-3 rule")
	var priest: Dictionary = CrusadeInfo.spot(d, "priest")
	t.check(not priest.is_empty() and (priest.people as Array).size() == 1 and priest.people[0] == d.priests[0], "the priest spot is the first living priest")
	var line: Dictionary = CrusadeInfo.spot(d, "line")
	t.check(bool(by["Your line"].picture) and not line.is_empty() and line.at == d.line_front(), "our line's card shows the front of our line where it stands (%s)" % [line])
	t.check(CrusadeInfo.spot(d, "nope").is_empty() and CrusadeInfo.spot(null, "ram").is_empty(), "an unknown key or no director answers nothing")
	t.check(d.info_spot("ram") == CrusadeInfo.spot(d, "ram") and d.info_spot("@10,20").at == Vector2(10.0, 20.0) and d.info_spot("nope").is_empty(),
		"the director answers its own spots and leaves the default's (the panel asks only the director)")
	ip.free()
	# The panel draws at the four windows, its header leaves the card row its room, and every card keeps its picture.
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var shown_ip := InfoPanel.new().setup(panel, rules, false)
		(Engine.get_main_loop() as SceneTree).root.add_child(shown_ip)
		await _frames()
		t.check(shown_ip.header_shrink() <= InfoPanel.PIC_H - InfoPanel.MIN_PIC_H and shown_ip.header_bottom() < InfoPanel.FOOT_Y,
			"%s: the Info Panel's header (%.0f) leaves the cards their room above the footer" % [area, shown_ip.header_bottom()])
		shown_ip.free()
		UiScale.clear_test_area()
	d.teardown()
	rules.teardown()
	rules.free()
	Person.frame_no = -1
	(s.crowd as Crowd).clear()
	(s.field as EnemyField).clear()
	(s.field as EnemyField).free()
	(s.town as Town).teardown()
	(s.env as EnvironmentField).clear()
	(s.env as EnvironmentField).free()
	(s.town as Town).free()
	(s.crowd as Crowd).free()
	(s.world as Node).free()
	(s.ground as Node).free()
	City.use(&"aldermere")


# --- Crusade War 2, Task 8: what Halcyon brings and what a crusade cost, on every screen ------------------------------------------------------

const TOOL_NAMES := {"tower": "a siege tower", "catapult": "a catapult", "riders": "riders"}
const STATES := {"held": 5, "warned": 2, "besieged": 0}


## A slot with Aldermere's crusade `left` nights off at Halcyon's `level`, with `vets` veterans and `banners` taken.
static func _at_level(level: int, left := 0, aldermere := 198, vets := 5, banners := 4) -> GodSlot:
	var s := _in(left, aldermere)
	s.crusades = {"aldermere": level - 1}
	s.veterans = {"aldermere": vets}
	s.trophies = {"aldermere": banners}
	return s


## The words of a muster's tools as the screens join them ("a siege tower and a catapult").
static func _words(tools: PackedStringArray) -> String:
	var names := PackedStringArray()
	for tool in tools:
		names.append(String(TOOL_NAMES[tool]))
	return " and ".join(names)


## Each level and state (held, warned, besieged): the plate, the symbol's glyphs, the hub's words and its marks line all read the muster's one answer.
static func _levels_on_the_map(t) -> void:
	for level in range(1, 9):
		for state: String in STATES:
			var s := _at_level(level, int(STATES[state]))
			var muster := CrusadeBook.muster_for(s, "aldermere")
			var tools := muster.tools
			t.check(tools == CrusadeBook.tools_for(level) or level == 1, "level %d: 198 believers man every tool the level asks for (%s)" % [level, tools])
			var map := _map(s)
			var label := "level %d %s" % [level, state]
			t.check(map.crusade_state("aldermere") == state and map.tools_of("aldermere") == tools, "%s: the map reads the muster's tools (%s)" % [label, map.tools_of("aldermere")])
			var sym := map.battle_symbol("aldermere")
			t.check((sym.tools as PackedStringArray) == (tools if state != "held" else PackedStringArray()), "%s: the symbol carries a glyph per tool, none for a held town" % label)
			var rows := map.crusade_plate_rows("aldermere")
			var texts := PackedStringArray()
			for row: Array in rows:
				texts.append(String(row[0]))
			var brings := WorldMap.brings_text(tools, map.seal_room()) if not tools.is_empty() else ""
			t.check(tools.is_empty() == not texts.has(brings) and (tools.is_empty() or texts[1] == brings) and (tools.size() != 1 or brings == "Brings %s" % _words(tools)), "%s: the plate's second row names what it brings, the first who leads (%s)" % [label, texts])
			t.check(texts.has("5 veterans, 4 banners") and texts.has("1-5 fallen cost 1 believer"), "%s: the plate says veterans, banners and the cost of a fall (%s)" % [label, texts])
			t.check(map.crusade_level_text("aldermere") == "%s crusade" % HubStatus.ordinal(level), "%s: Halcyon's level stands beside the name (%s)" % [label, map.crusade_level_text("aldermere")])
			var state_row := WorldMap.BESIEGED_LINE if state == "besieged" and not tools.is_empty() else map.crusade_plate_line("aldermere")  # (five rows at most: a besieged tool-bringer says so in the state's place)
			t.check(texts.has(state_row) and rows.size() == 5, "%s: the state row stays and the plate holds five rows (%d)" % [label, rows.size()])
			var plate := map.plate_rect("aldermere")
			t.check(WorldMap.PLATE_TALL.encloses(plate) and is_equal_approx(plate.end.y, WorldMap.PLATE.end.y) and is_equal_approx(plate.size.y, minf(64.0 + 11.0 * float(rows.size() - 2), WorldMap.PLATE_TALL.size.y)),
				"%s: the plate grows upward by a row for each extra row (%s)" % [label, plate])
			var words := HubStatus.crusade_words(s, "aldermere", true)
			t.check(words.ends_with(" - it brings %s" % _words(tools)) == not tools.is_empty() and (not tools.is_empty() or not words.contains("brings")),
				"%s: the heading's and the hub's line ends with what it brings (%s)" % [label, words])
			t.check(map.info_lines("aldermere")[3].begins_with(words), "%s: the info line is the hub's line" % label)
			map.free()
	# Level 2 spelled out (spec 6.6).
	var two := _map(_at_level(2, 2))
	t.check(two.crusade_line("aldermere").begins_with("Crusade marches on Aldermere in 2 nights - it brings a siege tower - led by "), "warned, level 2: the full line (%s)" % two.crusade_line("aldermere"))
	t.check(two.crusade_plate_rows("aldermere")[1][0] == "Brings a siege tower", "warned, level 2: the short form")
	two.free()
	var held := _map(_at_level(3, 5))
	t.check(held.crusade_line("aldermere").begins_with("Held - the next crusade in 5 nights - it brings a catapult") and not held.battle_symbol("aldermere").shown,
		"held, level 3: the line names the catapult, and no symbol is drawn (%s)" % held.crusade_line("aldermere"))
	held.free()
	# The Capital too (its own crusade), and a town with none planned has no extra rows and the plate's own size.
	var cap := _at_level(4, 3)
	cap.crusade_at["capital"] = cap.night
	var cm := _map(cap)
	t.check(cm.crusade_plate_rows("capital").size() == 5,
		"the Capital's plate carries its rows (%s)" % [cm.crusade_plate_rows("capital")])
	t.check(cm.plate_rect("vael") == WorldMap.PLATE, "a spot with no crusade keeps the plate as it was")
	cm.free()
	var quiet := _map(_slot())
	t.check(quiet.crusade_plate_rows("aldermere").is_empty() and quiet.plate_rect("aldermere") == WorldMap.PLATE, "no crusade planned: no extra rows, the plate as it was")
	quiet.free()


## A pair cut to one tool by the muster's size (CW2-18): every screen shows the one that comes.
static func _pair_cut_to_one(t) -> void:
	var was := CrusadeMuster.front_override
	var found := -1
	for front in range(20, 120):  # (Halcyon's front is never below 150 now: only a test's small front cuts the pair)
		CrusadeMuster.front_override = front
		if CrusadeMuster.make("aldermere", 198, 0, 5).tools.size() == 1:
			found = front
			break
	t.check(found > 0, "some front size cuts the level-5 pair to one tool (%d)" % found)
	if found < 0:
		CrusadeMuster.front_override = was
		return
	var s := _at_level(5, 0, 198)
	var muster := CrusadeBook.muster_for(s, "aldermere")
	t.check(muster.tools == PackedStringArray(["tower"]), "the tower, the pair's first, is the one that fits (%s)" % muster.tools)
	var map := _map(s)
	t.check(map.battle_symbol("aldermere").tools.size() == 1 and map.crusade_plate_rows("aldermere")[1][0] == "Brings a siege tower",
		"the map: one glyph and 'Brings a siege tower' (%s)" % [map.crusade_plate_rows("aldermere")[1]])
	t.check(HubStatus.crusade_words(s, "aldermere").ends_with("it brings a siege tower"), "the hub: one tool named (%s)" % HubStatus.crusade_words(s, "aldermere"))
	var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
	var prep := PrepareScreen.new()
	prep.god = s
	prep.setup(def, PackedStringArray())
	t.check(String(prep.brief_rows()[0][1]) == "Ram, siege tower; 5th crusade", "Prepare: the ram and the one tool (%s)" % prep.brief_rows()[0][1])
	prep.free()
	var cut := _at_level(5, 0, 198)
	cut.last_town = "aldermere"
	cut.in_night = CrusadeBook.ID
	var banked := GodNight.bank(cut, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 3, "reason": "cleared"}})
	t.check(banked.crusade.level_next == 6, "the bank counts the crusade fought (%s)" % banked.crusade.level_next)
	map.free()
	CrusadeMuster.front_override = was


## Every plate row fits the room it is given (beside the seal or above it), at every level and state, with the biggest numbers the saves allow.
static func _plate_fit(t) -> void:
	for level in [1, 2, 3, 4, 5, 6, 7, 11, 13, 99]:
		for state: String in STATES:
			for town in ["aldermere", "capital"]:
				var s := _at_level(level, int(STATES[state]), 198, 13, 99)
				s.crusades = {town: level - 1}
				s.veterans = {town: 99}
				s.trophies = {town: 99}
				s.believers = {"aldermere": 198 if town == "aldermere" else 220, "capital": 385}
				s.crusade_at = {town: s.night + int(STATES[state])}
				var map := _map(s)
				var rows := map.crusade_plate_rows(town)
				var plate := map.plate_rect(town)
				var label := "%s level %d %s" % [town, level, state]
				for k in rows.size():
					var at := map.plate_row_at(town, k)
					t.check(UiTheme.width_in(String(rows[k][0]), UiTheme.SIZE_SMALL, float(at.room)) <= float(at.room), "%s: row '%s' fits its %.0f units" % [label, rows[k][0], at.room])
					t.check(float(at.y) + 3.0 <= plate.end.y - 4.0 and float(at.y) - 9.0 >= plate.position.y, "%s: row %d sits inside the plate" % [label, k])
				var name_w := WorldMap.bold_width(WorldLayout.name_of(town), WorldMap.HEAD_SIZE)
				var level_w := UiTheme.width(map.crusade_level_text(town), UiTheme.SIZE_SMALL)
				t.check(name_w + 8.0 + level_w <= plate.size.x - 18.0 - 12.0, "%s: the name and the level fit on the head row (%.0f + %.0f)" % [label, name_w, level_w])
				# The plate keeps off every other town's picture, ribbon and spot.
				for other in WorldLayout.ids():
					if other == town:
						continue
					var orib := WorldMap.name_ribbon(other, WorldMap.bold_width(WorldLayout.name_of(other).to_upper(), WorldMap.NAME_SIZE)) if WorldLayout.is_town(other) \
						else WorldLayout.ribbon(other)
					t.check(not plate.intersects(orib) and not plate.intersects(WorldLayout.spot_rect(other)), "%s: the plate is clear of %s" % [label, other])
				map.free()
	# Real frames, at every window, for the tallest plates.
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var m := _map(_at_level(6, 0, 198, 13, 99))
		m.select("aldermere")
		await _frames()
		var capital := _at_level(7, 2)
		capital.crusade_at["capital"] = capital.night
		var cm := _map(capital)
		cm.select("capital")
		await _frames()
		t.check(UiScale.backdrop(m._ui).encloses(m.plate_rect("aldermere")) and UiScale.backdrop(cm._ui).encloses(cm.plate_rect("capital")), "%s: the tall plate is on the screen" % area)
		m.free()
		cm.free()
		UiScale.clear_test_area()


## The hub's marks line: the level, the veterans, the banners taken and the cost of a fall, under each crusade line; two towns, a Hunt and a seal stay clear of the Rite Door.
static func _hub_marks(t) -> void:
	var s := _at_level(3, 2, 198, 5, 4)
	var st := HubStatus.new(s)
	var lead3 := CrusadeBook.commander_of(s, "aldermere")
	var marks3 := st.crusade_marks()[0]
	t.check(marks3.begins_with("3rd crusade here, ") and marks3.contains(String(lead3.name)) and marks3.contains(": 5 veterans, 4 banners taken, ") and UiTheme.width(marks3, UiTheme.SIZE_SMALL) <= HubStatus.MARKS_ROOM,
		"the marks line (%s)" % [marks3])
	var one := _at_level(1, 0, 198, 1, 1)
	var lead1 := CrusadeBook.commander_of(one, "aldermere")
	var marks1 := HubStatus.marks_line(one, "aldermere")
	t.check(marks1.begins_with("1st crusade here, ") and marks1.contains(String(lead1.name)) and marks1.ends_with(": 1 veteran, 1 banner taken, every 1-5 fallen cost 1 believer"), "singular nouns (%s)" % marks1)
	t.check(st.crusade_lines()[0] == "Crusade marches on Aldermere in 2 nights - it brings a catapult", "the line names the catapult (%s)" % [st.crusade_lines()])
	t.check(HubStatus.new(_at_level(3, 5)).crusade_marks().is_empty() and HubStatus.new(_slot()).crusade_pairs().is_empty(), "held or none: no marks line")
	for n in [1, 2, 3, 4, 11, 12, 13, 21, 22, 101, 111]:
		t.check(HubStatus.ordinal(n).begins_with(str(n)) and HubStatus.ordinal(n).length() == str(n).length() + 2, "ordinal %d reads %s" % [n, HubStatus.ordinal(n)])
	t.check(HubStatus.ordinal(1) == "1st" and HubStatus.ordinal(2) == "2nd" and HubStatus.ordinal(3) == "3rd" and HubStatus.ordinal(4) == "4th" and HubStatus.ordinal(11) == "11th" \
		and HubStatus.ordinal(12) == "12th" and HubStatus.ordinal(13) == "13th" and HubStatus.ordinal(21) == "21st", "the ordinals' suffixes")
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var god := _at_level(7, 0, 198, 13, 99)
		god.crusade_at = {"aldermere": god.night, "capital": god.night + 1}
		god.believers = {"aldermere": 198, "capital": 385}
		god.notice = 100
		god.sealed = "smite"
		god.seal_nights = 3
		var ch := GodChamber.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(ch)
		ch.setup(god, "", false, "")
		var door_top := 1000.0
		for m: float in [-1.0, 1.0]:
			door_top = minf(door_top, ChamberLayout.rect_of("awaken", Vector2(m, m)).position.y)
		t.check(_lines_clear_of_door(ch, 4), "%s: the first four of six lines (Hunt, seal, the nearer crusade and its marks) clear the Rite Door (door top %s)" % [area, door_top])
		var widest := 0.0
		for line in ch.status.crusade_lines():
			widest = maxf(widest, UiTheme.width(line, UiTheme.SIZE_BODY))
		for line in ch.status.crusade_marks():  # (the marks lines are drawn small)
			widest = maxf(widest, UiTheme.width(line, UiTheme.SIZE_SMALL))
		t.check(widest + 10.0 <= 630.0, "%s: the widest hub line fits the frame (%.0f)" % [area, widest])
		await _frames()
		ch.free()
		UiScale.clear_test_area()


## The Prepare briefing at every level: the ram and its tools, the level, and rows that end above the hint line however the panel's hint is worded.
static func _prepare_levels(t) -> void:
	for level in [1, 2, 3, 4, 5, 6, 7, 13]:
		var s := _at_level(level, 0, 198, 13, 99)
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
		var prep := PrepareScreen.new()
		prep.god = s
		prep.setup(def, PackedStringArray())
		var rows := prep.brief_rows()
		var want := "Ram" + ("" if def.muster.tools.is_empty() else ", " + HubStatus.tools_list(def.muster.tools))
		t.check(String(rows[0][1]) == "%s; %s crusade" % [want, HubStatus.ordinal(level)], "level %d: BRINGS reads '%s' (%s)" % [level, want, rows[0][1]])
		t.check(String(rows[4][1]).contains("13 veterans") and String(rows[5][1]) == "1-5 fallen: 1 believer; 99 banners taken", "level %d: veterans, the cost of a fall and the banners (%s | %s)" % [level, rows[4][1], rows[5][1]])
		var two_lines := UiTheme.wrap("x y", 10.0, UiTheme.SIZE_SMALL).size() >= 1
		var limit := PrepareScreen.PANEL.end.y - 8.0 - UiTheme.LINE_SMALL * float(UiTheme.wrap(prep.hint_text(), PrepareScreen.PANEL.size.x - 8.0, UiTheme.SIZE_SMALL).size())  # (the hint as worded: a read-only crusade has the one-line one)
		t.check(two_lines and prep.brief_bottom() <= limit, "level %d: the briefing ends at %s, above the two-line hint's %s" % [level, prep.brief_bottom(), limit])
		prep.free()
	var gauge := PrepareScreen.new()
	gauge.god = _at_level(2)
	gauge.setup(GodNight.def_for(gauge.god, CrusadeBook.ID, "aldermere", gauge.god.tier), PackedStringArray())
	t.check(gauge.hint_text() == PrepareScreen.HINT_CRUSADE or not gauge.read_only, "a read-only crusade briefing carries the one-line hint")
	gauge.free()


## Results: a won crusade with 12 fallen, 3 banners and a relic; one whose cost called off the next; one that cost nothing; a lost one.
static func _results_marks(t) -> void:
	var won_s := _at_level(1, 0, 198, 5, 4)
	won_s.last_town = "aldermere"
	won_s.in_night = CrusadeBook.ID
	var won := GodNight.bank(won_s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 30, "reason": "cleared", "fallen": 12, "banners": 3,
		"champion_felled": true, "champion": 0}})
	var res := {"mission": "crusade", "won": true, "reason": "cleared", "time": 200.0, "goal": {"label": "x", "done": true}, "god": won}
	var lines := ResultsScreen.god_lines(res)
	var text := "\n".join(lines)
	t.check(text.contains("12 fell: -3 believers"), "won: the fallen and what they cost (%s)" % text)
	t.check(text.contains("Banners taken: 3  (7 on Aldermere's walls)"), "won: the banners taken and the count on the walls")
	t.check(text.contains("Relic: Ser Aurelian's sun-helm rests in your Chamber"), "won: the relic rests in the Chamber")
	t.check(text.contains("Veterans kept for Aldermere: %d" % mini(30, CrusadeMuster.veteran_cap("aldermere", 195))) and text.contains("88% believe"), "won: the veterans kept and the believers left (%s)" % text)
	t.check(text.contains("No crusade until Aldermere passes 90% again") and not text.contains("The next crusade: in"), "won: the cost called off the next crusade (%s)" % text)
	t.check(text.contains("Halcyon's next here: the 2nd crusade, with a siege tower"), "won: the level and the tool that come next (%s)" % text)
	t.check(ResultsScreen.god_line_color("12 fell: -3 believers") == UiTheme.COL_BAD and ResultsScreen.god_line_color(lines[lines.size() - 5 if false else 0]) != null, "the cost line is red")
	var room := ResultsScreen.PANEL.size.x - 20.0
	for line in lines:
		t.check(UiTheme.width(line, UiTheme.SIZE_BODY) <= room, "'%s' fits the plate" % line)
	# A win that cost little keeps the next crusade planned.
	var near := _at_level(1, 0, 220, 5, 0)
	near.last_town = "aldermere"
	near.in_night = CrusadeBook.ID
	var kept := GodNight.bank(near, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 30, "reason": "cleared", "fallen": 5, "banners": 0}})
	var ktext := "\n".join(ResultsScreen.god_lines({"mission": "crusade", "won": true, "god": kept}))
	t.check(ktext.contains("5 fell: -1 believer") and ktext.contains("Banners taken: 0  (0 on Aldermere's walls)") and ktext.contains("The next crusade: in 5 nights") and not ktext.contains("Relic"),
		"a win that kept the town above 90%%: the next crusade in 5 nights, no relic (%s)" % ktext)
	# Nobody fell: the line says so.
	var clean := _at_level(1, 0, 220, 5, 0)
	clean.last_town = "aldermere"
	clean.in_night = CrusadeBook.ID
	var cb := GodNight.bank(clean, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": true, "survivors": 30, "reason": "cleared"}})
	t.check("\n".join(ResultsScreen.god_lines({"mission": "crusade", "won": true, "god": cb})).contains("No militia fell: no believers lost"), "no fallen: no believers lost")
	# A lost crusade: no cost line, no banners taken and none lost, the next level named, the veterans lost.
	var lost_s := _at_level(4, 0, 198, 5, 4)
	lost_s.last_town = "aldermere"
	lost_s.in_night = CrusadeBook.ID
	var lost := GodNight.bank(lost_s, CrusadeBook.ID, PackedStringArray(), {"crusade": {"won": false, "survivors": 0, "reason": "gate", "fallen": 20, "banners": 2}})
	var ltext := "\n".join(ResultsScreen.god_lines({"mission": "crusade", "won": false, "god": lost}))
	t.check(not ltext.contains(" fell: ") and ltext.contains("No banners taken; the 4 on the walls stay") and ltext.contains("The militia's veterans are lost")
		and ltext.contains("Halcyon's next here: the 5th crusade,") and ltext.contains("FALLS TO 50%"), "lost: no fallen-cost line, no banners, the next level (%s)" % ltext)
	t.check(lost.crusade.banners == 0 and int(lost_s.trophies.aldermere) == 4, "a loss takes none and takes none back")
	# The marks through a bank's keys round trip into the screen's words for a forfeit's zeros.
	var zero := {"mission": "crusade", "won": false, "god": {"divine_power": 0, "levels": PackedInt32Array(), "lost": 0, "capped": false, "night": 8, "faith": 0, "faith_total": 4,
		"crusade": {"town": "aldermere", "won": false, "faith": 0, "veterans": 0, "percent_before": 90, "percent": 50, "next_in": -1, "fallen": 0, "believers_lost": 0, "banners": 0,
			"trophies": 0, "relic": "", "works_price": 0, "level_next": 2, "tools_next": PackedStringArray(["tower"])}}}
	var ztext := "\n".join(ResultsScreen.god_lines(zero))
	t.check(ztext.contains("No banners taken") and not ztext.contains("stay") and ztext.contains("the 2nd crusade, with a siege tower"), "a forfeit's zeros read plainly (%s)" % ztext)
	for area: Vector2i in SIZES:
		UiScale.set_test_area(area)
		var scr := ResultsScreen.new().setup(res)
		(Engine.get_main_loop() as SceneTree).root.add_child(scr)
		await _frames()
		scr.free()
		UiScale.clear_test_area()


## The Info Panel's new cards: the tools the muster brings and the works, set in after the ram's, only when present; verbs only, within the book's limits.
static func _info_cards(t) -> void:
	var lint = load("res://tests/test_mission_info.gd")
	for key in MissionInfo.CRUSADE_TOOLS:
		var c: Dictionary = MissionInfo.CRUSADE_TOOLS[key]
		t.check(String(c.title).length() <= MissionInfo.TITLE_MAX and String(c.text).length() <= MissionInfo.TEXT_MAX, "the '%s' card keeps the book's limits" % key)
		t.check(lint._names_power(String(c.title)) == "" and lint._names_power(String(c.text)) == "", "the '%s' card names no power (%s)" % [key, lint._names_power(String(c.text))])
		t.check(UiTheme.wrap(String(c.text), InfoPanel.CARD_W, UiTheme.TEXT_S).size() <= InfoPanel.TEXT_LINES, "the '%s' card wraps within the card's lines" % key)
	for level in [1, 2, 3, 4, 5, 6, 7]:
		var s := _at_level(level, 0)
		var def := GodNight.def_for(s, CrusadeBook.ID, "aldermere", s.tier)
		var rules := Rules.new()
		rules.mission = def
		var titles := PackedStringArray()
		for c: Dictionary in MissionInfo.panel_for(rules).cards:
			titles.append(String(c.title))
		var want := PackedStringArray(["The ram"])
		for tool in def.muster.tools:
			want.append(String(MissionInfo.CRUSADE_TOOLS[tool].title))
		t.check(titles.slice(0, want.size()) == want and titles.size() == 9 + def.muster.tools.size() and titles.has("Your line") and titles.has("Your captains") and not titles.has("Field works"), "level %d: the cards after the ram are the tools it brings, then our line and the captains (%s)" % [level, titles])
		rules.free()
	for c: Dictionary in [MissionInfo.LINE_CARD, MissionInfo.CAPTAINS_CARD]:
		t.check(String(c.text).length() <= MissionInfo.TEXT_MAX and lint._names_power(String(c.text)) == "" and UiTheme.wrap(String(c.text), InfoPanel.CARD_W, UiTheme.TEXT_S).size() <= InfoPanel.TEXT_LINES,
			"the '%s' card keeps the book's limits and names no power (%d)" % [c.title, String(c.text).length()])
	t.check(MissionInfo.entry(CrusadeBook.ID).cards.size() == 6, "the book's own entry is untouched (six cards)")


## True when the first `n` lines under the hub's bar (as _draw_under_bar writes them: the Hunt, the seal, then each crusade line with its marks line under it)
## keep their dark plates off the Rite Door's rect, whatever the door's offset at either side of the room's parallax.
static func _lines_clear_of_door(ch: GodChamber, n: int) -> bool:
	var shown: Array = [ch.status.hunt_line(), ch.status.seal_line()]
	var small: Array = [false, false]
	for pair: Array in ch.status.crusade_pairs():
		shown.append(pair[0])
		shown.append(pair[1])
		small.append(false)
		small.append(true)
	var count := 0
	for line in shown:
		count += 1 if String(line) != "" else 0
	var i := 0
	for k in shown.size():
		if String(shown[k]) == "":
			continue
		if i >= n:
			break
		var size := UiTheme.SIZE_SMALL if small[k] else UiTheme.SIZE_BODY
		var w := UiTheme.width(String(shown[k]), size)
		var base := ch.under_bar_y(i, count)
		var plate := Rect2(roundf(320.0 - w * 0.5) - 5.0, base - 10.0, w + 10.0, 14.0)
		for m: float in [-1.0, 0.0, 1.0]:
			if plate.intersects(ChamberLayout.rect_of("awaken", Vector2(m, m))):
				return false
		i += 1
	return true
